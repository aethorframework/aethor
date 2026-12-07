# Package managers

Install, remove and query the packages of the machine. Chosen by the install state
(`Config::PackageManager`), which delegates to the adapter.

Contract (class methods): `os_keys` (Array of Symbol, the operating systems it serves),
`supports_batch_install?`, `command` (String), `available?`, `install(formula)`, `uninstall(formula)`
and `installed?(formula)`. Adapters that batch also answer `install_all(formulas)`.

`docker_ce_apt.rb` is a helper of the `apt` adapter, not an adapter of its own.
