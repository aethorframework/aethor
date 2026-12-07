# Container runtimes

Drive Compose on a container runtime. `Pipeline::Runtime::Registry` dispatches each request to the
adapter of the active runtime; adapters inherit from `Pipeline::Runtime::Adapter`.

Contract (class methods): `runtime_id` (Symbol), `cli_name` (String), `dependents` (probe classes that
answer `availability`), `available?`, `availability`, and the requests `execute`, `status`, `logs` and
`exec`. The dependents sit in a directory named after the runtime (`docker/engine.rb`,
`docker/compose.rb`), next to the helpers that only that runtime needs.
