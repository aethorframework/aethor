# Adapters

Every interchangeable tool is an adapter in its own file. Nothing outside this directory (and
`config/locales/adapters/`) should name a vendor; `spec/package/vendor_boundary_spec.rb` holds the line
with no allowlist.

`registry.rb` is the one catalog; `kinds.rb` lists the kinds and `kind.rb` is one of them. A **kind** is a group of adapters that do the same job; each kind has
a **contract** (the class methods every adapter of the kind answers), a list of built-in adapters loaded
on first use, and, for some, the name an extension uses to add its own with
`extension.adapters(kind, klass)`.

| Directory | Kind (registry id) | Extension name | README |
|---|---|---|---|
| `host/package_managers/` | `package_managers` | none | [contract](host/package_managers/README.md) |
| `host/runtime_managers/` | `runtime_managers` | none | [contract](host/runtime_managers/README.md) |
| `host/vcs/` | `vcs` | none | [contract](host/vcs/README.md) |
| `host/hook_managers/` | `hook_managers` | none | [contract](host/hook_managers/README.md) |
| `runtime/` | `runtime` | none | [contract](runtime/README.md) |
| `capabilities/ingress/` | `ingress` | `:ingress` | [contract](capabilities/ingress/README.md) |
| `capabilities/<capability>/` | `tls`, `database`, `cache`, `messaging`, `storage`, `mail`, `discovery`, `metrics`, `dashboards`, `tracing`, `tracing_backend` | none | [contract](capabilities/README.md) |
| (extensions only) | `providers` | `:provider` | binding providers: `provider_id` |

`host/` adapters run a tool on the machine. `runtime/` adapters drive a container runtime.
`capabilities/` adapters serve one capability of the platform; the directory under it is the capability.
Each stands for one module of `modules/`, and the first built-in adapter of a capability is the module
the pipeline uses for it (`Pipeline::CapabilityRegistry` reads them).
Helpers that belong to one adapter (`docker/`, `consul/`) sit next to it.

## Adding an adapter

1. Add the file under the directory of its kind, with the class the registry names.
2. List it in `Kinds::ALL` in `kinds.rb` (built-in) with its id, path and constant. The first built-in
   adapter of a kind is its default.
3. Write its spec at the mirrored path and include the shared examples of its kind
   (`spec/support/adapter_contracts/`), for example `it_behaves_like "an ingress adapter"`.
4. Put every user-facing string that names the tool in `config/locales/adapters/`, or interpolate the
   name from the adapter where the string lives.
5. Run `script/generate_manifest`.
