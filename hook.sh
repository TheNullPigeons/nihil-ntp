# nihil-ntp shell hook - applies (or clears) the DC time offset for THIS shell.
# Sourced at shell startup, and re-sourced by the nihil-ntp() wrapper so a set /
# enable / disable takes effect immediately in the current terminal.
# Safe to source when nihil-ntp is unconfigured.

_nihil_ntp_apply() {
    local conf="${NIHIL_NTP_CONF:-/etc/nihil-ntp.conf}"
    local enabled=0 mode="" off="" lib=""

    if [ -f "$conf" ]; then
        # shellcheck disable=SC1090
        . "$conf" 2>/dev/null
        enabled="${NIHIL_NTP_ENABLED:-0}"
        mode="${NIHIL_NTP_MODE:-}"
        off="${NIHIL_NTP_FAKETIME_OFFSET:-}"
        lib="${NIHIL_NTP_FAKETIME_LIB:-}"
    fi

    if [ "$enabled" = "1" ] && [ "$mode" = "faketime" ] && \
       [ -n "$off" ] && [ -n "$lib" ] && [ -e "$lib" ]; then
        # Apply: preload libfaketime with the stored offset.
        export FAKETIME="$off"
        # FAKETIME_NO_CACHE is left unset: the offset comes from the environment,
        # which never changes in a running process, and re-reading it on every
        # call makes allocators that read the clock (Firefox) deadlock.
        unset FAKETIME_NO_CACHE
        # Without this, libfaketime shares a root-owned semaphore with child
        # processes: anything run as another user (sudo -u postgres) dies with
        # "ft_sem_lock failed: Permission denied", and john hangs.
        export FAKETIME_DISABLE_SHM=1
        # Only wall-clock time matters for Kerberos. Shifting the monotonic clock
        # turns relative timeouts into deadlines hours away once handed to the
        # kernel or to an unfaked peer process, so event loops hang.
        export FAKETIME_DONT_FAKE_MONOTONIC=1
        # A failed dlsym() mallocs its error message; in programs whose malloc
        # reads the clock (Firefox) that deadlocks. Let libfaketime skip the
        # symbols this libc lacks (upstream FAKETIME_IGNORE_SYMBOLS, PR #463).
        FAKETIME_IGNORE_SYMBOLS="$(FAKETIME_DEBUG_DLSYM=1 LD_PRELOAD="$lib" /usr/bin/true 2>&1 |
            sed -n 's/^\[FAKETIME_DEBUG_DLSYM\] Cannot find symbol: //p' | paste -sd, -)"
        export FAKETIME_IGNORE_SYMBOLS
        case ":${LD_PRELOAD:-}:" in
            *":${lib}:"*) ;;
            *) export LD_PRELOAD="${lib}${LD_PRELOAD:+:$LD_PRELOAD}" ;;
        esac
    else
        # Clear: drop any libfaketime entry we (or `faketime`) put in LD_PRELOAD.
        unset FAKETIME FAKETIME_NO_CACHE FAKETIME_DISABLE_SHM FAKETIME_DONT_FAKE_MONOTONIC FAKETIME_IGNORE_SYMBOLS
        case ":${LD_PRELOAD:-}:" in
            *faketime*)
                LD_PRELOAD="$(printf '%s' "$LD_PRELOAD" | tr ':' '\n' | grep -v faketime | paste -sd: -)"
                [ -z "$LD_PRELOAD" ] && unset LD_PRELOAD || export LD_PRELOAD
                ;;
        esac
    fi
}

_nihil_ntp_apply

# Refresh in the background (throttled inside nihil-ntp), without blocking the
# prompt or printing job-control noise.
if command -v nihil-ntp >/dev/null 2>&1; then
    ( nihil-ntp _maybe_refresh >/dev/null 2>&1 & ) 2>/dev/null
fi
