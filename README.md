nihil-ntp keeps Nihil containers on the time of a target NTP server, typically the domain controller, so Kerberos stops rejecting tickets for clock skew. By default it shifts the time seen by shell commands through libfaketime without touching the real clock; with `--clock` it sets the real system clock instead.

Want to know more? Go to the [project website](https://thenullpigeons.org).

## Getting started

nihil-ntp comes preinstalled in Nihil images. Install Nihil from the [getting started guide](https://thenullpigeons.org/docs/installation/linux).

The documentation for commands, modes, and limits is available on the [documentation site](https://thenullpigeons.org/docs/nihil-ntp).

## License

nihil-ntp is licensed under the GNU General Public License v3.0 or later (GPL-3.0-or-later). See [LICENSE](LICENSE) and [NOTICE](NOTICE). Versions published before this change remain available under the MIT License they were released with.
