# Package managers

Install, remove and query the packages of the machine. Chosen by the install state
(`Config::PackageManager`), which delegates to the adapter.

Contract (class methods): `os_keys` (Array of Symbol, the operating systems it serves), `native?`
(whether it is the host's own package manager: `apt` on Debian and Ubuntu and the distributions like them,
`pacman` on Arch and those like it, `homebrew` on macOS), `supports_batch_install?`, `command` (String),
`available?`, `install(formula)`, `uninstall(formula)` and `installed?(formula)`. Adapters that batch also answer
`install_all(formulas)`.

The choices on a host are the adapters whose `os_keys` include its OS; the suggestion is the first native one that
is available, else `homebrew` when it is a choice (`Config::PackageManager.choices` and `.suggestion`).

`docker_ce_apt.rb` is a helper of the `apt` adapter, not an adapter of its own.
