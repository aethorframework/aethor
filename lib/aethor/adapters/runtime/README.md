# Container runtimes

Drive Compose on a container runtime. `Pipeline::Runtime::Registry` dispatches each request to the
adapter of the active runtime; adapters inherit from `Pipeline::Runtime::Adapter`.

Contract (class methods): `runtime_id` (Symbol), `cli_name` (String), `dependents` (probe classes that
answer `availability`), `available?`, `availability`, and the requests `execute`, `status`, `logs` and
`exec`. The dependents sit in a directory named after the runtime (`docker/engine.rb`,
`docker/compose.rb`), next to the helpers that only that runtime needs.

Hooks with defaults (`Pipeline::Runtime::HostHooks`), the only way the rest of aethor reaches the engine and the
host through the active runtime (`PlatformStack.runtime_adapter`, `PlatformStack.engine`):

- `engine`: what `aethor init`, `aethor up` and `aethor doctor` ask of the engine: `ensure_engine(start:)` (an
  `EngineResult`), `availability`, `consent_needed?`, `start_question`, `unattended_start?`,
  `non_interactive_start?`, `prompt_message`, `permission_denied?(probe)` and `socket_guidance` (the fix for a
  socket the user may not open, or nil). The default is an engine aethor neither installs nor starts.
- `socket`: the socket of the engine the ingress mounts, or nil to keep the Compose file's.
- `prune_build_cache` and `prune_build_history` (`:skipped` by default).
- `compose_files`: the Compose file names it reads in a service's checkout (the specification's by default).
- `config_hashes(artifact_path)` and `config_hash_label`: the hash of each service's configuration in a Compose
  file and the label of a container that holds the one it was created from, or nil when the runtime cannot say,
  so drift is not checked. Docker extends `ComposeConfigHashes` (`compose config --hash`, the
  `com.docker.compose.config-hash` label); Podman keeps nil, since podman-compose is not known to give them.
- `image_registry`: where it pulls an image whose name has no registry (`ImageRegistry`), or nil.
- `display_name`: its name for people.

`socket_guidance`, when the engine has one, also gives the words of its consent (`message(key)`,
`next_steps`).

Docker and Podman share Docker Hub as that registry (`docker_hub.rb`).
