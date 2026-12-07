# Host adapters

Adapters that run a tool on the machine of the user, one directory per kind: `package_managers/`,
`runtime_managers/`, `vcs/`, `hook_managers/`. Each kind has a README with its contract.

- **Goes here:** one file per tool, behind the contract of its kind.
- **Not here:** which tool the user chose (`config/`), or installing the tools of the pack (`host/`).
