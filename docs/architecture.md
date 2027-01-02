# Architecture

How aethor is built, for a person or an agent who has not read the code. The rules for changing it are
in [`agents/standards.md`](agents/standards.md) and the step-by-step tasks in
[`workflows/`](workflows/README.md).

## What it is

aethor is one Ruby gem with one entry point, the `aethor` command. It takes a **workspace pack** (the
`.aethor/` directory of a product root), decides which **modules** the stack needs, renders Docker
Compose files and keeps the result running. The Community edition is local-only and serves one product
root per OS user.

| Piece | What it is |
|---|---|
| **Workspace pack** | `.aethor/workspace.yml` (the services, shared by every target) and `local.yml` (how they run on this machine: `host:` tools per OS and runtime manager, runtime, network, and profiles, which module provides each capability). Only `workspace.yml` is required: `Pack::Paths` takes `local.yml` from `examples/workspace-pack/` until the pack has its own (`aethor init --eject`) |
| **Module** | One piece of shared infrastructure: `modules/<name>/module.yml` plus `compose/<name>.compose.yml`. The gem ships twelve: postgres, redis, rabbitmq, minio, mailpit, consul, traefik, mkcert, prometheus, grafana, jaeger and otel |
| **Capability** | What a module provides (`database`, `cache`, `messaging`, `storage`, `mail`, `discovery`, `ingress`, `tls`, and the observability facets `metrics`, `dashboards`, `tracing`). A profile names the module for each |
| **Service** | A Rails API application listed in `workspace.yml`, cloned into `<product root>/<name>`. Its optional `aethor.yml` (`Workspace::Apps::ServiceManifest`) says how it builds and runs and how it is named; `Config::Entries::Repository` takes the name and description from `workspace.yml`, then from that file, then the key |
| **Adapter** | The tool behind something interchangeable: the tool of each capability (one per module), a package manager, a runtime manager, a VCS, a hook manager, a container runtime. All are found through `Aethor::Adapters::Registry` |

The gem ships `lib/`, `modules/`, `compose/`, `config/`, `examples/`, `vendor/` and the license files,
as listed in `MANIFEST`. Everything else (`spec/`, `script/`, `docs/`, `plans/`) is for maintainers.

## The pipeline

Every command that touches the stack walks the same stages, in this order. Each stage lives in
`lib/aethor/pipeline/<stage>/` and most have the same files: `engine.rb` (the entry), `schema.rb`
(constants), `errors.rb`, `validator.rb`.

| # | Stage | Directory | What it does |
|---|---|---|---|
| 1 | Pack | `pack/` | Reads and validates `workspace.yml` and the configuration documents; picks the active profile |
| 2 | Modules | `modules/` | Discovers `modules/*/module.yml` and checks each manifest |
| 3 | Resolution | `resolution/` | Chooses the active modules, orders them and resolves the capabilities they depend on |
| 4 | Graph | `graph/` | Builds the nodes and edges of the resolved stack |
| 5 | Wiring | `networking/`, `observability/` | Adds what the capabilities need: ingress routes, TLS, DNS, metrics scrape targets, tracing |
| 6 | Rendering | `rendering/` | Produces the Compose file and the config files (and the apps portal, with the static sites the extensions offer in its sidebar; its logo, fonts and palette come from `aethor-design-system`) |
| 7 | Reconcile | `reconcile/` | Compares the plan with what runs and applies the difference (stack, app migrations, image roll-outs) |
| 8 | Runtime | `runtime/` | Starts, stops and inspects through the container runtime (Docker or Podman) |

Around the pipeline: `lock/` generates and checks `aethor.lock` (the pinned images), `doctor/` runs
checks over every stage, `modules/bindings/` holds the provider contracts, and
`lib/aethor/workspace/binding/` enforces the one-product-root binding. The tools each stage uses (the
ingress, the TLS tool, the database...) are capability adapters in `lib/aethor/adapters/capabilities/`;
`pipeline/capability_registry.rb` reads the module of each capability from them.
`lib/aethor/pipeline/README.md` lists the stages the same way.

`aethor plan` runs stages 1 to 7 and prints the plan. `aethor up` renders, starts the stack and applies
the plan. `aethor doctor` runs the checks without changing anything (`--fix` offers to repair this machine).

## From a command to the pipeline

A command is three small layers, each in its own directory:

```
lib/aethor/cli/commands/<group>/<verb>.rb          Thor: arguments, options, help text key
lib/aethor/interactors/commands/<group>/<verb>.rb  the use case: one organizer per verb
lib/aethor/interactors/steps/<topic>/              the steps an organizer runs, shared between verbs
lib/aethor/workspace/, host/, adapters/, pipeline/ the work the steps call
```

- **`cli/`** is what the user types. `cli/commands/<group>.rb` is a help section (`Group`) and its
  verbs sit in `cli/commands/<group>/`. The command loader (`cli/command_loader/`) discovers them by
  directory, and extensions add directories. `cli/public_contract.rb` fixes the section order and the
  order of the verbs inside each section. `cli/concerns/` holds what several commands share (resolving
  an application, consent prompts, reconcile mode).
- **`interactors/`** holds one use case per command, with the shell, prompt and spinner injected so a
  spec can run it. `interactors/base.rb` is the shared base. `interactors/commands/` has exactly one
  file per verb of `cli/commands/` (`help` has none): an organizer that runs steps from
  `interactors/steps/<topic>/` in order. Thor calls one interactor per verb and never sequences them.
  A step that has to ask in the middle of a sequence (the answer depends on what an earlier step did)
  asks through `consent`, which the CLI injects (`cli/consent.rb`); the prompts stay in `cli/`. A step
  stops the verb without an error with `halt` (exit 0) after it said why.
- **`workspace/`** is the user's workspace: `apps/` (detecting an application, its init steps and the
  container contract), `repositories/`, `skills/` and `binding/` (the product root of the installation).
  **`host/`** is the machine: the tool catalog and installer, and the consent and guidance for host changes.
- **`presenters/`** formats results and guidance.
- **The look of the terminal is not here.** The palette, the logo, the status column of reports, the spinners
  and the layout of the help come from the gem `aethor-cli-kit` (`AethorKit`), which `aethorify` uses too.
  `aethor` gives it what is its own through `lib/aethor/support/kit.rb`: the version the logo shows and the
  words it prints (`config/locales/support/kit/en.yml`). To change a color, a frame or a layout, change the
  kit and raise its version; the characterisation fixtures here show the effect when `aethor` takes it.

The four groups and their commands:

| Group | Commands |
|---|---|
| `workspace` | `init`, `add`, `remove`, `sync` |
| `local` | `up`, `down`, `restart`, `status`, `logs`, `rebuild`, `profile`, `plan` |
| `app` | `shell`, `exec`, `test`, `debug` |
| `root` | `doctor`, `help`, `self-update`, `implode` |

An application is named by its first argument. When it is omitted, the command uses the checkout the
user is in, or the only application of the workspace.

## Where things are

`lib/aethor/README.md` is the map of the gem, and every directory under `lib/aethor/` has a
`README.md` saying what goes in it and what does not (`spec/package/layout_directories_spec.rb` fails
on a directory without one, and on a top-level directory the map does not name).

```
bin/aethor                  entry point of the command
bin/sandbox                 maintainer tool: build and try the gem in an isolated sandbox
lib/aethor/
  boot/                     loads extensions and locales, then the CLI (community.rb, entry.rb)
  cli/                      THE COMMANDS: Thor classes, command loader, shared concerns
  interactors/              ONE USE CASE PER COMMAND, plus reusable steps (stack, repos, runtime...)
  workspace/                the user's workspace: apps, repositories, skills, installation binding
  host/                     the machine: tool catalog and installer, host consent and guidance
  presenters/               how results and guidance are shown
  pipeline/                 THE PIPELINE: pack, modules, resolution, graph, networking,
                            observability, rendering, reconcile, runtime, lock, doctor
  adapters/                 interchangeable tools, found through registry.rb: host/ (package managers,
                            runtime managers, vcs, hook managers), runtime/ (docker, podman), capabilities/
  config/                   per-user install preferences and the host tool catalog
  extensions/               the extension API (registry, loader, policies, configuration kinds, services,
                            static sites, pack files)
  support/                  small helpers: process runner, host OS, XDG paths, locale, kit glue,
                            validation helpers
modules/<name>/module.yml   one manifest per module
compose/<name>.compose.yml  the Compose fragment of each module
config/locales/             every user-visible string, mirroring lib/ (I18n)
config/host_os/             host tools per operating system
examples/workspace-pack/    the sample workspace.yml `aethor init` copies, and the packaged defaults of the other files
script/                     generate_manifest, installed_gem_acceptance, sandbox
dev/                        maintainer tools, never packaged: move.rb, load_every_file.rb, dead_code/,
                            mirror_allowlist.yml
spec/                       mirrors lib/aethor/; spec/package holds the packaging and boundary specs
docs/                       this documentation
```

### Where does a file go?

| It is | It goes in |
|---|---|
| An `aethor` command | `lib/aethor/cli/commands/<group>/<verb>.rb`, its use case in `lib/aethor/interactors/commands/<group>/` ([adding a command](workflows/adding-a-command.md)) |
| A piece of shared infrastructure (a database, a broker) | `modules/<name>/module.yml` and `compose/<name>.compose.yml` ([adding a module](workflows/adding-a-module.md)) |
| A tool that can be swapped (an ingress, a package manager, a database) | `lib/aethor/adapters/<group>/<kind>/<tool>.rb` ([adding an adapter](workflows/adding-an-adapter.md)) |
| A step an organizer runs | `lib/aethor/interactors/steps/<topic>/`, under the topic it acts on |
| Knowledge of the user's checkouts (apps, repositories, skills) | `lib/aethor/workspace/` |
| A check or action on the host that is not one tool's knowledge | `lib/aethor/host/` |
| The wording of a consent or remediation | `lib/aethor/presenters/guidance/` |
| A color, the logo, a spinner frame or the layout of the help | The gem `aethor-cli-kit` (its own repository), never a copy here |
| The logo, the typeface or a color of the apps portal (the web identity) | The gem `aethor-design-system` (its own repository): the portal copies its files at render time (`WorkspaceApps::Schema::Portal::BRAND_ASSETS`) and maps its variables onto its own in `templates/styles/tokens.css`, never a copy here |
| The version or the words the kit prints for `aethor` | `lib/aethor/support/kit.rb` and `config/locales/support/kit/` |
| A stage of the pipeline | `lib/aethor/pipeline/<stage>/` |
| A health check | `lib/aethor/pipeline/doctor/checks/` ([adding a doctor check](workflows/adding-a-doctor-check.md)) |
| A user-visible string | `config/locales/`, in the directory that mirrors the file using it |
| A process or OS helper used everywhere | `lib/aethor/support/` |
| A maintainer tool | `script/` or `bin/sandbox` |

## The workspace binding

The first successful `aethor init` claims the product root and stores it in
`${XDG_STATE_HOME:-~/.local/state}/aethor/community-installation.yml`. Every command on a pack checks it
(`Pipeline::ProductRoot.require_pack!`), and a different root is refused until `aethor init --rebind` moves
the binding, which also stops the stacks the workspace bound before started (their volumes stay).
`workspace/binding/installation_binding.rb` owns this, and an extension policy (`installation_binding`)
can switch the enforcement off.

The binding belongs to the per-user state directory, so another `XDG_STATE_HOME` is another installation;
the specs and `script/installed_gem_acceptance` rely on that to run apart from the operator's state.

A product root under OS temporary storage (`Dir.tmpdir`, `/tmp`), judged by where the directory really is,
is refused. Only the test harness accepts one (`ProductRoot.allow_temp_root`, or
`AETHOR_ALLOW_TEMP_PRODUCT_ROOT=1` for the processes it starts), and such a root claims no binding.

## The workspace name

`metadata.name` of `workspace.yml` names the Compose project, its network, the app databases
(`<name>_<service>_development`) and the hosts (`<service>.<name>.localhost`). One render reads it once:
the Compose renderer takes it from the graph (`ComposeContext`), not from the file again. Every Compose
call then takes the project from the `name:` of the rendered file (`Runtime::ComposeProjectName`), so a
run never mixes two names. When the file is edited during a start, the start stops after the render
(`WorkspaceRenamedError`) and nothing is created under the new name.

After a rename, `aethor up` and `aethor init` retire the stack of the former name
(`PlatformStack::RenamedStacks`). `aethor doctor` reports what the rename left
(`PlatformStack::Leftovers`): the images built for this product root under another name, found by the
`org.aethorframework.workspace.root` and `org.aethorframework.workspace.name` labels the renderer puts on
each build; the databases of the workspace's services under another name, in its own database; and the
volumes of the name `aethor.lock` still records. Only the first two are deleted by `doctor --fix`, after
asking: volumes carry no owner, and in a multi-workspace installation another workspace may still have
that name, so doctor only gives the command.

## Configuration

Three kinds of file say what runs, and nothing runs that they do not say:

| File | What it holds | Read by |
|---|---|---|
| `${XDG_CONFIG_HOME:-~/.config}/aethor/host.yml` | The machine's choices: runtime, runtime manager, ingress, DNS, TLS. It is the host's, outside every pack; a file that leaves one out is refused | `Pipeline::Pack::LocalSource` and the host's adapters (`adapters/`) |
| `.aethor/workspace.yml` | The workspace and its contract: services, `network.domain`, `policy`, and `capabilities` (each with its `contract`, `module`, `version` and `resources`). `capabilities: {}` runs none; a file without `capabilities` is refused | `Pipeline::Pack::Workspace::Contract`, `CapabilitiesSchema` |
| `.aethor/profiles/<name>.yml` | A variant: only what differs. It inherits what it does not name, changes the keys of a map it names, turns a service or a capability off with `false`, and may set `network.domain` and `policy` | `Pipeline::Pack::Variants` (`.resolve` is the rule), checked by `VariantCheck` |

A variant is checked against the contract (the version within the contract's major, the extensions, no running
service that relies on a capability the variant turns off) by `aethor doctor`, before `aethor up`, and when
`aethor profile NAME` selects it. The selected name is `.aethor/state/profile`; `ActiveProfile` checks it.

`Support::YamlWriter` is the one writer of these files: it changes a key path line by line, so comments, order and
layout stay as they are, and refuses what it cannot place (a flow collection, an anchor, a list) with the key
named. `aethor migrate` uses it, and it is public to extensions, which use it for the files they change. A file
the writer wrote is read back by the same contract that reads it at the next command.

Ingress, TLS and DNS are the host's platform and are not in the contract or the variants. Static hosting and the
gateway are capabilities aethor owns: the gateway merges the services' OpenAPI documents into one route table
(`Pipeline::Gateway::Table`) that `aethor up` renders, and static hosting serves a directory at a subdomain (see
`extension.static_sites` below). Each is an adapter behind the same registry as the others, so nothing outside an
adapter names a tool.

## Extensions

A gem that sets `spec.metadata["aethor_extension"]` to a require path is loaded after boot. Its file
calls `Aethor::Extensions.register(name)` and can add command directories, doctor checks, locale files,
provider, ingress, gateway and static hosting adapters, configuration kinds, gems updated by `aethor self-update`, and named
policies. The registry is frozen after loading. A configuration file that no installed kind owns is
reported as not supported by this installation, unless an extension declared it with `pack_files`.
`lib/aethor/extensions/` is the API; see the README ("Extensions") for how a user sees it.

These points let an extension work with the workspace without private names. The others (stack listeners, targets, host access, the portal, the ingress's networks and TCP routes, policies and capability kinds) are in the table of the extensions README:

| Point | What aethor does |
|---|---|
| `Extensions::Services.for(product_root)` | Reads `workspace.yml` (without the services `services.skip` leaves out) and each service's `aethor.yml`, and returns one `Service` per service with its checkout and API versions. `ServiceManifest::ApiVersions` decides the versions: the manifest's `spec.api.versions`, else the one `spec.api.openapi` names, else the `swagger/v*/swagger.yaml` folders |
| `extension.static_sites(provider)` | When the Compose file is rendered, `WorkspaceApps::StaticSites` adds one web server service per served site (on, its directory there), with the directory mounted read-only and an ingress route for `<subdomain>.<network domain>`. A site that is off or not built gets no service; `StaticSites.placements` and `.listing` still give it, with its state and the extension's hint, for the commands that show it (the whole hint) and the portal (the inactive chip shows `aethor doctor` and copies it on a click; the extension's doctor check says the step). A subdomain cannot be the portal's (`apps`), a service's or a module's. Aethor never writes into the directory |
| `WorkspaceApps::AppsPortal.model(product_root:)` | Builds the apps portal's data (the apps, the capabilities and their cards, the static sites, the texts, the header's actions, the graph and its layouts) without writing a file, as a `PortalModel::Model` with a `schema_version`; every string is HTML-escaped and nothing in it names an asset, a class or a DOM structure (a node says its `kind`, the key of its `icon` in aethor-design-system, its `language` or adapter, the `url` it opens, the `check` of its health and its `details`), so a page of another process draws it with its own markup. The static portal is rendered from the same model |
| `PlatformStack::NodeCatalogue` | The verbs aethor runs on a workspace and on each service (the words of the command, what it takes, whether it removes something, whether it needs a terminal and so is only a command to copy, the states of a service or a capability it is offered in) and the states of a node, `starting` included, as data (`to_h`, `json`) with a `schema_version`, and `state_of` for a container of `compose ps`. A page or a tool that shows a workspace reads it instead of keeping its own list |
| `extension.pack_files(*names)` | `Pack::ConfigurationLayout` treats these files of `.aethor/` as known, so `unsupported_configurations` does not report them |
| `extension.workspace_section(name, contract)` | `Pack::Workspace::Contract` takes each owned section out of the file before the key validator runs and adds the errors of the section's contract, prefixed `<name>.`. A top-level key that neither aethor nor an installed extension owns is reported as not a section of `workspace.yml`, with the advice to install the extension that owns it or remove it |

## Files aethor writes

| What | Where |
|---|---|
| Per-user state | `${XDG_STATE_HOME:-~/.local/state}/aethor/` |
| Per-user data (the skills copy linked into each service) | `${XDG_DATA_HOME:-~/.local/share}/aethor/skills/` |
| Rendered Compose files, what they were rendered from (`render-inputs.json`) and TLS material (a certificate for the domain and each host the ingress routes, not `*.<domain>`) | `render/` in the product root |
| The pack | `.aethor/` in the product root |
| Cloned services | `<product root>/<name>` |
| The locks of the verbs that write (`definition.lock`, `render.lock`, `node-<service>.lock`, `checkout-<service>.lock`, and each holder's record in `<file>.holders/`) | `.aethor/state/locks/` in the product root |

Nothing is written inside the installed gem.

## One write at a time

`Pipeline::Runtime::WorkspaceLock` is what keeps two processes of aethor from writing one thing of a workspace at
once. A lock is a `flock` on a file under `.aethor/state/locks/`, taken without waiting; the system lets it go when its
process ends, so a killed verb leaves nothing. A lock has a level (definition, render, node, checkout) and a mode
(shared, exclusive) (`WorkspaceLock::Claim`). `WorkspaceClaims` says what each verb needs, from the writes it does, and
`Interactors::Concerns::HoldsWorkspaceLock` is what a step includes to write holding them, so an extension that calls a
step without the CLI takes them too.

- **One order, no waiting.** The locks of a verb are taken by level (definition, render, nodes, checkouts) and by name,
  and the ones already taken are let go when one is refused. Two verbs never wait for each other, so they cannot
  deadlock: the second fails at once and says which lock is busy and which verb holds it (the holders write a record of
  their own, so a shared lock can name one of several).
- **Nested verbs hold a lock once.** A verb that runs another in the same process asks again for what it needs, and
  takes only what it does not hold. Asking for a lock exclusive when the process holds it shared raises
  `WorkspaceLock::Upgrade`: converting a `flock` is not atomic, so the outer verb must ask for the stronger mode.
- **The render is short.** A start or restart takes the render exclusive only while it renders, then asks again for
  the nodes of the service and what it depends on, read from the render it just wrote.
- **Compose accepts it.** Two Compose commands at once on different services of one project, and a render beside
  Compose, were checked on Docker and on Podman (`podman-compose`) before the node lock was made per service.

## Packaging, checks and releases

- `aethor.gemspec` ships exactly the files `MANIFEST` lists. `script/generate_manifest` rebuilds it and
  `--check` verifies it; `spec/package/` fails when it is out of date.
- `spec/package/forbidden_terms_spec.rb` scans the packaged files, the tracked specs, scripts and
  workflows, and the documents, for terms that must not appear in a public repository.
- CI (`.github/workflows/ci.yml`) runs RSpec, the installed-gem acceptance
  (`script/installed_gem_acceptance`, which builds the gem and runs it from a temporary directory),
  and RuboCop and Reek.
- A release is a merged pull request that ran `bin/bump`: the Release workflow sees the untagged version
  on `main`, tags it and publishes it to RubyGems with trusted publishing ([releasing](workflows/releasing.md)).

## Public surface, kept stable

The command names, flags and output of `aethor help`; the pack file formats and `apiVersion`
(`aethorframework.org/v1alpha1`); `aethor.lock`; the extension API. Moving internal files is free;
changing these breaks users.
