# Pipeline

The product: what turns a workspace pack into a running stack. Each directory is a stage, and most
have the same files: `engine.rb` (the entry), `schema.rb` (constants and paths), `errors.rb`, a
`validator.rb` and a contract.

The stages, in the order a command runs them:

| Stage | What it does |
|---|---|
| `pack/` | loads `.aethor/` (`workspace.yml`, `local.yml` and the files of extension kinds) and resolves the active profile; `pack/workspace/` is the `workspace.yml` document |
| `modules/` | discovers the catalog modules and binds the profile to them; `modules/bindings/` holds the provider adapters of pack bindings |
| `resolution/` | resolves capabilities, dependencies and observability facets into one definition |
| `graph/` | builds the graph of modules, services, networks and secrets from that definition |
| `networking/` | validates routing and TLS, provisions certificates, wires the ingress |
| `observability/` | wires metrics, dashboards and tracing, and writes their configuration |
| `rendering/` | renders the Compose document and the apps portal |
| `reconcile/` | compares the target with what runs and plans the changes |
| `runtime/` | drives Compose on the container runtime |

`lock/` (the `aethor.lock` file) and `doctor/` (health checks) run over every stage.
`product_root.rb` finds the workspace on disk, and `capability_registry.rb` is the vocabulary of
capabilities and the module each uses, read from the capability adapters.

Tool knowledge does not live here: it is in `lib/aethor/adapters/`.
