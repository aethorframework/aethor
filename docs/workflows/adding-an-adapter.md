# Adding an adapter

An adapter is the code that knows one tool, behind a contract the rest of aethor calls. Nothing outside
the adapter names the tool. `Aethor::Adapters::Registry` (`lib/aethor/adapters/registry.rb`) is the one
catalog: it lists the kinds, their contracts and their built-in adapters, and `lib/aethor/adapters/README.md`
and the README of each kind state the contracts in words.

| Kind (registry id) | Directory | Methods of the contract | How it is selected |
|---|---|---|---|
| Ingress (`ingress`) | `lib/aethor/adapters/capabilities/ingress/` | `ingress_id`, `route_labels(name:, host:, port:)`, `dashboard_labels(host:)` | `network.ingress` in `local.yml`, through `Pipeline::Networking::IngressAdapters` |
| Package manager (`package_managers`) | `lib/aethor/adapters/host/package_managers/` | `os_keys`, `supports_batch_install?`, `command`, `available?`, `install`, `uninstall`, `installed?` | the user's choice stored by `Config::PackageManager` |
| Runtime manager (`runtime_managers`) | `lib/aethor/adapters/host/runtime_managers/` | `command`, `available?`, `install`, `exec` | the name in `host.runtime_manager` of `local.yml`, through `Config::RuntimeManager` |
| VCS (`vcs`) | `lib/aethor/adapters/host/vcs/` | `command`, `available?`, `clone`, `pull` | `Config::Vcs` (git only today) |
| Hook manager (`hook_managers`) | `lib/aethor/adapters/host/hook_managers/` | `command`, `available?`, `install`, `config_files`, `install_command` | the hook manager whose `config_files` the checkout has (`lib/aethor/workspace/apps/init_steps/hooks.rb`) |
| Capability tool (`database`, `cache`, `messaging`, `storage`, `mail`, `discovery`, `tls`, `metrics`, `dashboards`, `tracing`, `tracing_backend`) | `lib/aethor/adapters/capabilities/<capability>/` | `module_name`, `display_name`, `port`, `routed?`, `credentials`, `healthcheck_test` (`Capabilities::Service`), plus what the capability needs (see `capabilities/README.md`) | the first built-in adapter of the kind; `Pipeline::CapabilityRegistry` reads its module |
| Container runtime (`runtime`) | `lib/aethor/adapters/runtime/` | `runtime_id`, `cli_name`, `compose_cli`, `dependents` (engine and compose checks), the requests, and optionally `projects_of` (the Compose projects a Compose file started, so a stack left under a former workspace name can be stopped; none by default) | `runtime.implementation` in `local.yml`; `Pipeline::Runtime::Registry` |

## Steps

1. **Read the closest adapter.** Copy `adapters/capabilities/ingress/traefik.rb` (labels),
   `adapters/host/package_managers/homebrew.rb` (commands) or `adapters/runtime/podman.rb` (runtime). Implement
   every method of the contract and none outside it.
2. **One tool per file, tool knowledge inside it.** Labels, flags, config file names and command
   lines are constants or private methods of the adapter. A string such as `"traefik.http.routers"`
   outside it is a bug.
3. **Register it** in `Kinds::ALL` in `lib/aethor/adapters/kinds.rb`: the id, the path under
   `lib/aethor/adapters/` and the constant. The first built-in adapter of a kind is its default, so a
   new tool goes after the current one unless it should replace it. A new kind gets a directory with a
   `README.md` stating its contract. A new ingress also needs the module that runs it
   ([adding a module](adding-a-module.md)). A capability adapter (`adapters/capabilities/<capability>/`)
   stands for one catalog module and answers `module_name`, `display_name`, `port`, `routed?`,
   `credentials` and `healthcheck_test` (see `Capabilities::Service`); the module names, ports and
   credentials the pipeline uses come from these adapters.
4. **Strings** the user sees go to `config/locales/` (see the standards). A string that names the tool
   goes to `config/locales/adapters/`, or takes the name from the adapter where it lives
   (`%{tool}` with `adapter.display_name`). What Aethor asks beyond the contract is an optional hook
   (`Aethor::Adapters::Hooks.call`).
5. **Host tools.** An adapter that needs a program on the host declares it in `tools.yml`, in the
   directory named after its file (`runtime/docker.rb` and `runtime/docker/tools.yml`), in the shape of
   `host:` in `local.yml`: `tools` per OS (`all`, `macos`, `linux`), each a list of `name` and `options`
   with the per-package-manager `formula`. `Host::AdapterTools` reads it for the active runtime, runtime
   manager and capability adapters, so `aethor init` installs the tool and the doctor names the adapter
   when it is missing; a pack never has to list it.
6. **Specs.** One at the mirrored path (`spec/aethor/adapters/<path>_spec.rb`) that includes the shared
   examples of the kind from `spec/support/adapter_contracts/` (`it_behaves_like "an ingress adapter"`)
   and exercises each method with the real class. Doubles only for the process the adapter would run.
7. **Try it** in `bin/sandbox`, with the workspace choosing the new adapter.
8. **Manifest and docs.** Run `script/generate_manifest`. Add a line under `## [Unreleased]`.

An adapter that should come from outside the gem (a vendor's own tool) is better shipped as an
extension: `Aethor::Extensions.register` accepts `adapters(:ingress, klass)` and
`adapters(:provider, klass)` ([architecture](../architecture.md#extensions)).
