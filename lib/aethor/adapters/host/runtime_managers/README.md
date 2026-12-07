# Runtime managers

Install and run language runtimes for a workspace (`Config::RuntimeManager`).

Contract (class methods): `command` (String), `available?`, `install(*tools, chdir:)` and
`exec(*command_parts, chdir:, tools:)`. The adapter may add `trust(chdir:)` and `untrusted?(chdir:)`
when its tool asks for it.
