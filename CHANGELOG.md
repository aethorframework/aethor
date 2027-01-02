## [Unreleased]

## [0.21.0] - 2027-01-01

### Added

- Verbs that write a workspace do not run beside another that writes the same thing. A second verb that needs a lock
  another holds fails at once, with exit 1, and names the lock and the verb: `Another verb holds the node cart of
  this workspace: aethor down cart (pid 4242). Run this one when it ends.` The locks are by level (the definition, the
  render, a node and a checkout, shared or exclusive), so `aethor sync` runs beside `aethor down postgres` and `aethor
  up cart` beside `aethor down pay`, and `up cart` is refused beside `down postgres` because starting `cart` takes
  `postgres`. `up`, `down`, `restart`, `rebuild`, `sync` (and `--fresh`), `add`, `remove`, `init`, `profile NAME` and
  `doctor --fix` take them; `status`, `logs`, `plan`, `doctor`, `profile` with no name and `add --dry-run` take none.
  A question (`sync --fresh`, `remove --delete`) is asked before the locks are taken, and a process that ends leaves
  none behind. The lock files are in `.aethor/state/locks/` (`Pipeline::Runtime::WorkspaceLock`,
  `Pipeline::Runtime::WorkspaceClaims`, and `Interactors::Concerns::HoldsWorkspaceLock` for a step that writes).

## [0.20.0] - 2026-12-31

### Changed

- `aethor status` shows one frame. Its header gives aethor's version with the workspace and its profile, and the
  addresses of the host and of the workspace's portal (the portal's only while a container of the stack runs). Two
  tables follow with the same columns and a led on each row: what the host runs for every workspace (only when an
  extension adds it) and the workspace, with every service of `workspace.yml` and of the stack (`Not created` for one
  with no container yet). A line for each problem comes last, with the command that fixes it (`… Run: aethor up`). The
  `ok  docker stack status` line and the lines after the table (targets, portal, sites) are gone. `aethor status APP`
  shows the table of APP alone.
- The workspace's certificate names the domain and each host its ingress routes (the services' routes, the modules'
  endpoints and the ingress dashboard, `Networking::IngressHosts`), not `*.<domain>`. A browser sends the requests of
  a host over a connection it has open to another only when that connection's certificate names the host too, so with
  the wildcard a host something in front of the workspace serves (an extension's, under the same domain) was asked
  of the workspace's ingress, which answered `404 page not found`. The names stamp beside the certificate already
  writes it again when a route is added or removed.
- `aethor doctor` and `aethor status` say what is behind the render, with `aethor up` as the fix. Each render writes
  beside the Compose file a digest of what it is made from (`render-inputs.json`, `Pipeline::Runtime::RenderInputs`):
  `workspace.yml`, the profile and the variants, each `aethor.yml`, `aethor.lock`, `host.yml`, and the versions of
  aethor and of the extensions loaded; the render is behind when one of them moved since (`Checks::RenderDrift`). A
  container is behind when the hash Compose labelled it with is not the one `compose config --hash` gives its service
  now (`Checks::ContainerDrift`, `PlatformStack::ContainerDrift`); the hashes are read once per version of the
  rendered file. Runtime adapters answer `config_hashes` and `config_hash_label`
  (none by default; Docker's from `ComposeConfigHashes`; Podman's compose is not known to give them, so it is not
  checked). In `aethor status` a container behind has a red led, and each finding
  is a line under the tables.
- In a terminal, `aethor status` follows the workspace: the frame is read again every 2 seconds and drawn in place
  (`Cli::Live::View`), with `live · Ctrl+C · <time>` under it, until Ctrl+C, which leaves the last frame and exits 0;
  Ctrl+C lets the frame being read finish, so no command of the runtime is cut off in the middle. The frame is drawn
  in place by the terminal rows it takes, wrapped lines included, and a resize of the terminal draws the last frame
  again at once on a cleared screen, even while the next one is being read. The keyboard does not echo while the view
  draws, so a key pressed does not move the cursor off the frame. `--static`, a pipe or a file, and `aethor status APP` print it once, with the exit
  code as before.
- A service built here shows `built <the first 8 of its image id>` in the table of the stack, not the whole id.
- `Extensions::TargetReport` takes a `view` (`Extensions::TargetView`), all optional: the table of the target
  (`scope`, `:host` or `:workspace`), the Compose service it is (its row is merged into that one), the address the
  host offers (`url`), the cells of its row (`uptime`, `image`, `:process` for a process, `ports`) and the command
  that fixes it (`fix`).

## [0.19.0] - 2026-12-31

### Added

- `aethor up|down|restart|logs` accept the Compose service of a static site the stack serves
  (`aethor restart aethor_site_<name>`): `NodeResolver` takes it and lists it among the services in its refusal.
- The portal model (schema 3) gives every node (an application, a capability and a static site) a `lifecycle`: the
  Compose service the verbs of the stack take, or, when there is none, why (`PortalLifecycle`): a service that is
  not cloned, not a Rails application, with an invalid `aethor.yml` or without its development image; a capability
  no adapter provides or whose module runs no container (`tls`); a site that is off or not built.

## [0.18.0] - 2026-12-30

### Added

- `aethor doctor` finds the containers of other projects that hold a host port the rendered stack publishes, the
  cause of "port is already allocated" on `aethor up`: it names each port and its container, and says to stop that
  workspace or container, then run `aethor up` (`Checks::BusyPorts`, in Containers).

### Fixed

- When a render or a stack listener refused `aethor up`, `restart` or another action on the stack, the command said
  only that it was unable to, with the runtime's own lines: what the render or the listener said was lost. The
  action keeps it (`Pipeline::Runtime::FailureReport`) and the command says it, once its spinner has finished.

## [0.17.0] - 2026-12-30

### Added

- When `aethor up` fails to start the stack, it names the container that holds a host port the stack publishes (for
  example `Port 80 of this machine is in use by the container workspace-traefik-1.`) and says how to free it, instead
  of leaving only the runtime's "port is already allocated" lines. The ports come from the rendered Compose file and
  the holders from the runtime's own CLI, so it works the same on any runtime adapter.
- `aethor up`, `down`, `restart` and `logs` take a capability the stack runs as APP, by its Compose service
  (`aethor restart postgres`) or by what it provides (`aethor restart database`). A capability that several modules
  provide (`tracing`) asks for one of them by name; a service of `workspace.yml` wins over a capability of the same
  name; a name that is neither lists the services of `workspace.yml` and of the stack. `rebuild`, `shell`, `test` and
  the other commands that act on the code of a service still take only a service.
- `NodeCatalogue` lists the verbs of a capability (`capability_up`, `capability_down`, `capability_restart` and
  `capability_logs`), which take a `capability` and are offered in the states a service's are.
- `Pipeline::Runtime::PortConflicts.of(compose_file, cli_name:)` returns those conflicts for any Compose file, so an
  extension that starts a Compose project of its own can report them the same way.

### Changed

- The header of the apps portal is one row of 3.4rem, a panel like the sidebar and the graph, in place of the tall
  centred hero: the brand on the left, the theme switch on the right (it moves from the sidebar's head), and a free slot
  in the middle. The three panels share one corner radius and the same space to the edges of the page and between them.
- Every node of the sidebar, a microservice or a capability, has the same chip and opens a flyout: a chip has the led
  of its state, the icon of its kind (the language of a microservice), its name (the button that opens the flyout), a
  button to open its address when it has one, and a line with its description or else its address. The chips are as
  tall as each other, with or without a description. The adapter's logo and name move to the flyout.
- The flyout is the same for every node: its kind, its name and the adapter or the language it is made with, a
  description of two lines, an Open button (disabled when the node opens nothing), a `Connection` section with the
  address first and then the settings to copy, and its `Details` (the port and the health check). A microservice
  and a capability that is not active have one too.
- The led of a running node is green; the colours of the other states are the CLI's. This needs
  `aethor-design-system` 0.5 (the gemspec asks for `~> 0.5`), which also gives the sidebar chips their fixed height.
- `PortalModel::SCHEMA_VERSION` is 2. Each node of the model says its `kind`, the `icon` of its kind (a key of
  aethor-design-system's icons), its `url`, the `check` of its health (`GET /up`, `pg_isready`) and its `details`; a
  microservice also its `language`. The model has a `header` with the `actions` the page draws (`theme`), and a page
  of another process adds its own.
- `NodeCatalogue` has a `starting` state (a container that runs and whose health check has not passed) and offers a
  service that starts what it offers one that runs. Its verbs have an `interactive` flag, and `app_shell`, `app_test`
  and `app_debug` (`aethor shell`, `test` and `debug`) are the ones that need a terminal, so a client shows them as a
  command to copy and does not run them.

### Documentation

- `docs/architecture.md` lists `WorkspaceApps::AppsPortal.model` and `PlatformStack::NodeCatalogue` among the data an
  extension can read.

## [0.16.0] - 2026-12-29

### Added

- `NodeCatalogue` lists the verbs that add and remove a service: `add_remote` (`aethor add REMOTE`), `add_new` and
  `add_new_dry_run` (`aethor add NAME`, with `--dry-run`), `remove` and `remove_delete` (`aethor remove NAME`, with
  `--delete --yes`, destructive). What a verb takes is now one of `takes` (`app`, `service`, `profile`, `remote`,
  `name`), listed in `to_h`.

## [0.15.0] - 2026-12-29

### Added

- A stack listener (`extension.stack_listener`) may answer `changed(event)`: aethor calls it after any action on the
  workspace's stack succeeded, one service's included (`aethor down cart`), so what shows the state of the stack
  learns that it moved. `starting`, `started` and `stopped` are called as before.

## [0.14.0] - 2026-12-29

### Added

- `PlatformStack::NodeCatalogue`: the verbs `aethor` runs on a workspace and on each of its services, the states of a
  node (`running`, `unhealthy`, `stopped`, `missing`) and the states each service verb is offered in, as plain data
  (`to_h`, `json`) with a `schema_version`, for a page or a tool to read instead of keeping its own list. It also
  classifies a container of `compose ps` into one of those states (`state_of`).

### Changed

- The apps portal is built with `aethor-design-system` 0.4.0, whose graph script can take fresh data while a page is
  open. The static page looks and behaves as before. The gem still accepts `~> 0.3`.

## [0.13.0] - 2026-12-29

### Added

- `AppsPortal.model(product_root:)`: the data of the apps portal (apps, capabilities, static sites, texts, the
  graph and its layouts) with no markup, built without writing a file and whichever provider serves the portal, for
  a page of another process to show. It carries a `schema_version`. The static page is rendered from it.
- `Support::YamlWriter#delete(path)`: removes a key with what is under it, keeping the comments around. It refuses
  what `#set` refuses: a flow collection, an anchor, an alias, a tag, a block scalar or a list.

### Changed

- The styles and scripts of the apps portal, and its fonts and logo, come from `aethor-design-system` 0.3
  (`~> 0.3`). The rendered portal keeps them under `css/`, `components/`, `fonts/` and `logo/`, so the logo is at
  `logo/aethor-logo.svg` and no longer at the root of the portal.

## [0.12.0] - 2026-12-28

### Added

- `extension.portal(provider)`: an extension serves the apps portal in place of the static one. The provider answers
  `url(domain:)` with the portal's URL for the workspace's network domain, or nil to leave the static portal. While
  a provider answers one, the stack renders no static portal and `aethor init`, `up`, `restart` and `status` print
  that URL (even when the stack has no ingress module). Without a provider nothing changes.

## [0.11.0] - 2026-12-27

### Added

- `extension.capability_kind(name, contract)`: an extension adds a kind of capability under `capabilities:` of
  `workspace.yml`. Aethor hands its value to the extension's contract (problems reported as
  `capabilities.<name>.<message>`), lets a variant change it or turn it off with `false`, binds no module for it,
  and gives the extension what the selected profile resolves (`Aethor::Extensions::Capabilities.for(product_root,
  name)`). A kind neither aethor nor an installed extension has is refused.
- The request a configuration kind's resolver receives carries the `product_root` of the pack.

### Changed

- `.aethor/local.yml` is no longer read. A pack that still has it is refused, as `workstation.yml` and
  `configurations/` already were, with the step: install aethor 0.10.2 and run its `aethor migrate`, which moves it
  to `host.yml`, `workspace.yml` and `profiles/`. `aethor migrate` now writes aethor's defaults where the files lack
  them (the network, with `<metadata.name>.localhost` as its domain; the policy; the example's capabilities, which
  it names) and renames the names of an earlier release in the services.

- aethor runs nothing its files do not say. A `workspace.yml` without `capabilities` (and no `local.yml`) is
  refused instead of running the example pack's, and `capabilities: {}` runs none; a `host.yml` that does not choose
  the `runtime`, `runtime_manager`, `ingress`, `dns` or `tls` is refused instead of taking `examples/host.yml`'s.
  Each refusal names the file and what it lacks; `aethor migrate` writes aethor's defaults there, and `aethor
  doctor` (`local_configuration`) reports them as an error. Upgrade through 0.10.2 and run its `aethor migrate`
  first to keep what an earlier release ran: from 0.11 it writes the new example's sections.
- `aethor init` writes the host's choices `host.yml` lacks before it seeds the pack, and seeds the workspace named
  after the product root's directory (`metadata.name`, `metadata.displayName` and `network.domain`
  `<name>.localhost`, instead of `sample`) with the example's variants in `profiles/`.
- The example pack runs only what a workspace needs: the database and the API gateway. The cache and the
  observability are written commented out. The database's version is its major (`"18"`, the image's tag that
  follows its fixes; a full version pins one). `profiles/minimal.yml` runs the database alone (`gateway: false`).

### Fixed

- A render before `aethor.lock` exists gives each module's image the tag the lock would pin (`postgres:18`, not
  `postgres`).
- A variant that changes a capability the workspace does not declare (`database: { resources: false }` with no
  `database`) no longer stops the resolution with a `NoMethodError`.

## [0.10.2] - 2026-12-27

### Fixed

- What aethor ran from its packaged defaults was not in any file: a `workspace.yml` without `network`, `policy` or
  `capabilities` (and no `local.yml`) ran the example pack's, and the choices `host.yml` does not make came from
  `examples/host.yml`. `aethor migrate` and `aethor init` now write them (the sections into `workspace.yml`, line
  by line; the host's choices into `host.yml`) as they run, so they can be read and changed there, and
  `aethor doctor` (`local_configuration`) names each one still taken from the defaults.

### Deprecated

- The packaged defaults of a pack's contract: from 0.11, a `workspace.yml` without `capabilities` is refused (run
  `aethor migrate`), and `capabilities: {}` means none.

## [0.10.1] - 2026-12-27

### Fixed

- `gem install aethor` no longer stops while it documents the gem: RDoc could not parse
  `Config::HostFile::Invalid`, a class opened under the constant that holds the `HostFile` Data class. A spec
  runs RDoc over `lib/` as the install does.

## [0.10.0] - 2026-12-27

### Added

- `aethor migrate` (`--dry-run`) moves the configuration of an earlier release to the files that replace it: the
  host's choices of `.aethor/local.yml` to `host.yml` (those it does not make yet), `network.domain`, `policy` and
  the default profile to `workspace.yml` (the sections it lacks, written line by line so its comments stay), each
  other profile to `profiles/<name>.yml` (a variant of the default), `services.skip` to `.aethor/state/skip`, then
  removes `local.yml`; it names the tools of `host.tools`, which are no longer installed. In each service's
  `aethor.yml` it renames `spec.build.dockerfile` to `spec.build.file`. [Migrating to 0.10](docs/migrating-to-0.10.md) has the
  table of what goes where.
- `aethor doctor` notes a pack that still has `local.yml` (`local_configuration`) and the services that still use
  the names of an earlier release (`workspace_apps`), each with `aethor migrate` as the fix.
- `Support::YamlWriter`, public to extensions: sets a value at a key path of a block-style YAML document line by
  line (a scalar in place, keeping its comment; the missing keys at the end of the deepest mapping), renames a
  key, writes the file atomically, and refuses a path it cannot place (a flow collection, an anchor, a list) with
  the key named.
- `Pipeline::Pack::Variants.difference`, the inverse of `resolve`.

- The host's file, `$XDG_CONFIG_HOME/aethor/host.yml` (`kind: Host`): the choices made once for a machine, outside
  every product's repository. It holds the package manager, the locale, the VCS, the runtime manager and the
  hook manager the host chose; `aethor init` writes it when it is missing, with what the state files of earlier
  releases held (`<state dir>/package_manager` and `<state dir>/locale` are still read while the file does not
  say). `aethor doctor` checks it (`host_file`): missing, unreadable, a key aethor does not read, or a choice no
  adapter serves. `aethor implode` removes it with the other per-user directories.
- The package manager adapters answer `native?` (the host's own package manager: `apt` on Debian, Ubuntu and
  those like them, `pacman` on Arch and those like it, `homebrew` on macOS). The choices on a host are the
  adapters that serve its OS, and the suggestion the first native one that is available, else `homebrew`.
- `workspace.yml` holds the workspace's contract: `network.domain`, `policy` and `capabilities.<kind>` with its
  `contract` (`engine`, the major `version`, `extensions`) and what the default profile runs (`module`, `version`,
  `resources`). A version outside the contract's major is refused, naming both. When `workspace.yml` declares
  `capabilities`, the local configuration is built from it and from the host's file (runtime, runtime manager,
  ingress, DNS, TLS, static hosting), and the pack needs no `local.yml`; the other profiles of one still there are
  kept. Without `capabilities`, `local.yml` is read as before.
- Variants: `.aethor/profiles/<name>.yml` (`kind: Profile`) is a profile resolved over the capabilities of
  `workspace.yml`. It inherits what it does not name, resolves a map it names key by key, and `false` turns a
  capability, a facet or a service off; it may set `network.domain` and `policy`, which apply, with its services
  turned off skipped, on the machine that selects it. `aethor profile` lists and selects them; a variant wins over
  a `local.yml` profile of the same name. The contract is checked on what each variant resolves to, and a variant
  that turns off a capability a service it keeps relies on (`spec.database` or `spec.requires` of its
  `aethor.yml`) is refused, naming both, by `aethor profile NAME` and while it is the active one.
  `Pipeline::Pack::Variants.resolve` and `Pipeline::Pack::VariantCheck.capability_errors` let an extension's
  configuration kind resolve and check its own files the same way.
- Runtime adapters answer hooks for what aethor asks of the engine and the host (`Pipeline::Runtime::HostHooks`):
  `engine`, `socket`, `prune_build_cache`, `prune_build_history`, `compose_files`, `image_registry` and
  `display_name`, with defaults for a runtime aethor neither installs nor starts. A host tool may declare a
  `probe` (a command line) that tells it is present.

### Changed

- The example pack is `workspace.yml` with its contract and `profiles/minimal.yml`; `examples/host.yml` holds the
  host's defaults (the runtime, the runtime manager, the ingress and its version, the DNS, the TLS) for what
  `host.yml` does not say. A `workspace.yml` without `capabilities` takes the example's, so a pack needs no
  `local.yml`. `.aethor/local.yml` is read for this release only, and only when the pack has its own; it no
  longer falls back to a packaged copy. `aethor init --eject` writes `profiles/minimal.yml`.
- The services this machine leaves out are in `.aethor/state/skip`, one name per line (`services.skip` of a
  `local.yml` is still read).
- A service's development image is the file `spec.build.file` of its `aethor.yml` names, else the first of
  `Dockerfile.dev`, `Containerfile.dev`, `dev.dockerfile` and `dev.containerfile` its checkout has; `aethor doctor`
  says which it builds when there are several. `spec.build.target` builds one stage of a multi-stage image (a single
  `Dockerfile` for development and production). The start script is no longer part of the contract: the image
  starts what it names (`bin/docker-entrypoint.dev` is no longer required). The schema of `aethor.yml` accepts
  `spec.build.file` and `spec.build.target`, and keeps `spec.build.dockerfile` as deprecated (still read for this
  release).
- Docker is a vendor like the others: nothing outside its runtime adapter names it. The consent to join the
  `docker` group comes from the engine's socket guidance (`Cli::Concerns::ResolvesRuntimeSocket`; the copy moved
  to the Docker adapter's locale), and `Cli::Consent#socket_ready?` replaces `docker_socket_ready?`.

- Everything that talks to the container engine goes through the workspace's runtime adapter: ensuring and
  starting the engine, the consent to start it, the `docker` group guidance, the socket the ingress mounts, the
  build cache and history prunes, the Compose file names of a service's checkout and the registry of image names
  without one. With `runtime: podman`, none of them runs `docker`. The engine's messages name the runtime.
- The database, discovery and ingress code asks the adapter the workspace selected (`Pipeline::BoundAdapters`: the
  one that stands for the module the resolved graph binds), not the kind's default adapter fixed when aethor loads;
  any ingress adapter's module counts as the ingress. A service's `spec.database.engine` defaults to the
  workspace's database, and `aethor doctor` reports one the workspace's contract does not name. The apps portal
  is served by the workspace's static hosting adapter, whose default is the kind's.
- The observability stage (metrics, dashboards, tracing and its backend) wires the adapters the profile runs
  (`Pipeline::Observability::Selection`), not the default adapter of each kind: the scrape edges and file, the
  dashboards' datasource, the collector's configuration, the mounts and the trace environment. The constants
  `METRICS_MODULE`, `DASHBOARDS_MODULE`, `TRACING_MODULE`, `TRACING_BACKEND_MODULE`, `TRACING_ENV`,
  `TRACING_EXCLUDED_MODULES`, `DEFAULT_PORTS` and `SCRAPE_TARGETS` of `Observability::Schema` are gone
  (`Schema.default_ports` and `Schema.scrape_targets` cover every adapter of each kind).
- The ingress contract is neutral: an adapter answers `render(compose, plan)`, where the plan
  (`Pipeline::Networking::IngressPlan`) says what the ingress serves (the namespace, the runtime's socket, the HTTPS
  routes, the dashboard's host, the TCP routes) and the adapter makes its own edits. It replaces `route_labels`,
  `dashboard_labels`, `join_network`, `use_docker_socket` and `tcp_route`; Traefik renders the same labels and
  command as before. `IngressHost` takes `socket:` (was `docker_socket:`).
- The adapters' host tools are declared in `tools.yml` (was `host.yml`), next to the adapter's file.

### Removed

- `config/host_os/`: which package managers serve a host, and which one to suggest, is the adapters' answer.
  `Support::HostOs` keeps `os_key` and gains `release_ids` (the distribution's `ID` and `ID_LIKE`).

## [0.9.0] - 2026-12-26

### Added

- `extension.host_access(provider)`: how a capability that publishes no host port is reached from the host, for an
  extension that turns the `host_ports` policy off. The provider answers `endpoint(name)` with the connection fields
  that reach it (`host`, `port` and `ssl_mode` of an entry in front of the stacks, or the `command` that opens a
  way), or nil. The apps portal shows them in place of the host and the port, and keeps the database and its
  credentials, so a client on the host can connect.
- `extension.ingress_tcp(*kinds)`: capability kinds, such as `:database`, that the workspace's ingress also routes
  by TCP. Each module of those capabilities gets an entrypoint on its own port in the ingress, routing every
  connection to it; nothing is published on the host. An entry in front of the stacks that joins the ingress's
  network (`extension.ingress_networks`) reaches the capability there. The ingress adapter answers the new optional
  hook `tcp_route`; Traefik does.
- The edge routes protocols other than HTTPS by host name. `Edge::Mounts#listeners` gives the host port of each
  protocol, named by the module that speaks it, and `Edge::Routes#by_name` maps each protocol's host names (such as
  `postgres.cart.localhost`) to addresses. On that protocol's listener the edge terminates TLS by host name and
  passes the plain protocol on, so the service needs no TLS. The optional hook `edge_protocols` lists the protocols
  an adapter routes by name, and it raises `ArgumentError` for any other. The Traefik edge routes `postgres`: it answers Postgres' STARTTLS with options that offer the ALPN
  name `postgresql` (libpq 17 and later drop a server that offers none they know), so a client connects with
  `sslmode=require`.

## [0.8.0] - 2026-12-26

### Added

- `extension.stack_listener(listener)`: aethor calls the listener's `starting(event)` before an action that starts
  the workspace's containers (`up`, `restart`), its `started(event)` after that action succeeded, and its
  `stopped(event)` after the whole stack stopped (`stop`, `down`, `purge`), so an extension can prepare what the stack needs outside it, such as a network made elsewhere,
  and release it after. The event names the action and its services. A listener that cannot do its part raises
  `NetworkingError`, and the action fails as a render does.

- `extension.target(target)`: a part of the workspace or of the host that an extension adds to `aethor status` and
  `aethor rebuild` besides the stack's services. `aethor status` prints each target's summary after the services;
  `aethor status NAME` prints its detail and exits 1 when it is not healthy, so a CI job can run it as a check;
  `aethor rebuild NAME` rebuilds it when the target can be. A service of `workspace.yml` with the same name wins.

### Fixed

- The Traefik ingress reads the labels of its own workspace's containers only
  (`--providers.docker.constraints` on the Compose project). Its Docker provider read every container on the host,
  so two workspaces up at once each saw the other's routers, both named `dashboard` and possibly services of the same
  name, and Traefik dropped every router defined twice: each workspace answered 404.
- A runtime request for a Compose file named outside a product pack (an extension's own project) no longer stops
  on the missing pack while aethor tells it apart from the workspace's stack: without a pack, it is not that stack.

## [0.7.0] - 2026-12-25

### Added

- `extension.ingress_networks(*names)`: Docker networks made outside the workspace that its ingress joins, declared
  `external`, with the ingress at `<namespace>-ingress` on each, for an extension that runs one entry in front of
  several stacks. The services stay on the workspace's network; a workspace without such an extension renders as
  before.
- The ingress adapter's optional edge hooks: `edge_service(mounts)` returns the Compose service of an entry on the
  host's ports 80 and 443, and `edge_config(routes)` its configuration, passing each workspace's domain through by
  SNI to its ingress and terminating TLS itself, with only `http/1.1` offered, for the hosts it is given
  (`Ingress::Edge::Mounts`, `Ingress::Edge::Routes`). Traefik implements them; aethor does not run the edge.

### Fixed

- `Adapters::Hooks.call` passes keyword arguments on to the hook.

## [0.6.0] - 2026-12-25

### Added

- The `gateway` capability: a workspace's API gateway at `api.<domain>`, behind the ingress. A profile of
  `.aethor/local.yml` declares it (`gateway: { module: traefik-gateway }`); a workspace without it renders as before.
  Its routes come from the services' OpenAPI documents: each path template and its methods go to the service that
  declares them, at the port of its `aethor.yml`, every API version included, and any other path is a 404. Two
  services declaring the same path and method stop the render and are both named. The render writes the table
  (`gateway/table.json`) and the gateway's configuration (`gateway/routes.yml`) beside the Compose file. The built-in
  adapter is Traefik (module `traefik-gateway`, apart from the ingress's); the kind is open to extensions
  (`gateway_id`, `subdomain`, `route_config`). The apps portal lists it in the edge lane, and `aethor doctor`
  counts its paths, or names the two services of a path they both declare before `aethor up` meets it.
- The `static_hosting` adapter kind: the web server of the static sites extensions offer (`extension.static_sites`).
  `network.static_hosting` of `.aethor/local.yml` chooses it; `nginx` (the `nginx:alpine` image of before) when it
  says nothing, so a workspace renders as before. The kind is open to extensions (`static_hosting_id`, `image`,
  `document_root`, `port`); an unknown one stops the render with its name.

- The `host_ports` policy (on by default): an extension that runs the stacks behind its own entry turns it off, and
  then no service of the stack publishes a port on the host (neither the ingress on 80 and 443 nor the database on
  its host port) and the apps portal leaves the database's port out. A workspace without such an extension renders
  as before.

### Changed

- `aethor` is reserved as a workspace name (`metadata.name`): its domain would be aethor's own. A workspace that has
  it is reported by `aethor doctor` and refused by the commands that load it, with the reason.

## [0.5.4] - 2026-12-24

### Changed

- Apps portal: the chip of a static site that is off or not built shows only `aethor doctor`, without the state (`off: `), which the inactive chip already shows and which left the text cut, and a click copies the command (`Copied` for a moment). The step is the extension's to explain in its doctor check, so the chip and its tooltip no longer carry it. A site whose extension gives no hint still shows its state.

## [0.5.3] - 2026-12-24

### Changed

- Apps portal: the chip of a static site that is off or not built says its state and `run aethor doctor` (`off: run aethor doctor`) instead of the whole step, which did not fit; the step is in the chip's tooltip. `aethor up`, `restart` and `status` still print the whole step.

## [0.5.2] - 2026-12-24

### Fixed

- Apps portal sidebar: every chip has the same height, whatever closes its first line (a host, a status or an adapter logo). The host of a static site stays on one line, cut with an ellipsis as a microservice's is, instead of wrapping onto a second line. The count of each section (`4 active`) is aligned to the right.

## [0.5.1] - 2026-12-24

### Changed

- Requires `aethor-cli-kit ~> 0.1.3`. Versions 0.1.1 and 0.1.2 collapsed the spacing of a status message that fits the terminal, so the aligned columns of `doctor` and `init` (`Workspace     4 images`) lost their padding. 0.1.3 keeps them.

## [0.5.0] - 2026-12-24

### Added

- Extension API: `extension.workspace_section(name, contract)` lets an extension own a top-level section of `.aethor/workspace.yml`. Aethor validates the rest of the file and reports what the extension's contract finds in the section as `<name>.<message>`.

### Changed

- A top-level key of `workspace.yml` that neither aethor nor an installed extension owns is reported as `<key> is not a section of workspace.yml; install the extension that owns it, or remove it`.

## [0.4.0] - 2026-12-24

### Changed

- The apps portal takes the Aethor logo, the Exo 2 typeface with its licence and the palette and glows from the new dependency `aethor-design-system ~> 0.1`, copied into the rendered page; aethor no longer carries a copy of them. The page looks the same. The shadow of the graph is now `--graph-shadow`, so it cannot be mistaken for the brand's `--aethor-shadow`.
- `NOTICE` credits Exo 2 through `aethor-design-system` and gives the current path of the capability logos.

### Added

- Extension API: a static site has a state. `StaticSite` takes `enabled:` (default `true`, so a provider written for `0.3` is unchanged) and `hints:` (`off:` and `not_built:`, the step that moves the site on); `#state` is `:off`, `:not_built` or `:served`, and only a served site gets a service. An off site is still checked for clashes with the other sites, the portal, the services and the modules.
- The apps portal lists the static sites the extensions offer in a section of the sidebar above the microservices: a lit chip that links to a served site, an inactive one with its state and the extension's hint for the others. The section is not drawn when no extension offers a site. Static sites are not nodes of the graph.
- `aethor up`, `aethor restart` and `aethor status` print one line per static site under the portal line: its URL when it is served, else its state and hint (`docs  not built: <hint>`).

## [0.3.0] - 2026-12-23

### Added

- Extension API: `Aethor::Extensions::Services.for(product_root)` reads the services of a workspace (name, display name, description, checkout, whether it is cloned and its `aethor.yml` is valid, and its API versions with the OpenAPI document of each) without changing the current product root.
- Extension API: `extension.static_sites(provider)` serves a directory of static files in the stack at `<subdomain>.<network domain>`. The rendered Compose file gets one web server service per site whose directory exists, routed through the ingress. A site cannot use the subdomain of the apps portal, a service or a module.
- Extension API: `extension.pack_files(*names)` declares YAML files of `.aethor/` that an extension owns, so `aethor doctor` does not report them as not supported.

## [0.2.0] - 2026-12-23

### Added

- `aethor down --remove` also removes the containers (and, for the whole stack, its network and the containers of services it no longer has). The volumes stay.
- `aethor doctor` reports the containers of the stack that are on a network it no longer has, which cannot start again, with `aethor down --remove` and `aethor up` as the next steps.
- `aethor doctor` reports what a former `metadata.name` left: the images built for this product root under it, the databases of the workspace's services under it, and the volumes of the name `aethor.lock` records. `aethor doctor --fix` deletes the images and databases after asking again (Enter is no, `--yes` accepts); for the volumes it gives the command, since another workspace may have that name.
- The images the stack builds carry the labels `org.aethorframework.workspace.root` and `org.aethorframework.workspace.name`, so a workspace finds the ones it built under a former name and never those of another workspace. The rendered Compose file changes, so the next `aethor up` builds the images and creates the containers again.

### Fixed

- Editing `metadata.name` in `workspace.yml` while `aethor init` or `aethor up` started the stack could leave containers of the new name on the network of the former one, after which every start failed with `could not find a network matching network mode`. Every Compose call of a run now takes the project from the rendered file, one render uses one name, and a start whose `workspace.yml` was renamed after the render stops with `metadata.name of .aethor/workspace.yml changed from A to B while the command ran. Run it again`.
- `aethor down`, `aethor status` and the other commands that do not render reach the stack that runs, under the name it was rendered with, after `metadata.name` changed.

## [0.1.0] - 2026-12-21

First release of the Community edition.

### Added

#### The CLI

- `aethor` with 20 flat commands, each with one name and no aliases, in four sections of `aethor help`: Workspace (`init`, `add`, `remove`, `sync`), Runtime (`up`, `down`, `restart`, `status`, `logs`, `rebuild`, `profile`, `plan`), Applications (`shell`, `exec`, `test`, `debug`) and General (`doctor`, `help`, `self-update`, `implode`). Setup steps (host tools, lock, CA trust, reconcile) run inside `init`, `up` and `doctor --fix` instead of being commands of their own.
- The help of every command is a summary of at most three lines, an `Examples:` block and its options as they are typed (`--profile NAME`, `-v, --verbose`); `aethor init help`, `aethor help init` and `aethor init --help` show the same page. The details are in `docs/commands.md`.
- `aethor -v` and `aethor --version` print the version only. After a command, `-v` is `--verbose`.
- On a terminal, the Aethor mark sits above `aethor`, `aethor help` and `aethor --version`: the logo in half blocks, drawn in the proportions of the terminal's cell, with the wordmark and the version (`A E T H O R · 0.1.0`) beside it. `AETHOR_LOGO=truecolor` draws it in 24-bit color. Into a pipe, with `NO_COLOR` or `TERM=dumb`, nothing is drawn; `FORCE_COLOR` draws it anyway.
- The output speaks in the palette of the brand (`ok` in mint, `warning` in amber, `error` in coral, violet for titles and next steps), in 24-bit color where the terminal has it, else the nearest of 256, and never paints the terminal's background. On a light background (`AETHOR_THEME=light`, `COLORFGBG`, or the terminal's answer to OSC 11) it uses the deep shades. The palette, the logo, the spinners and the report writer come from `aethor-cli-kit`, shared with `aethorify`.
- An error no command handles stops it with one line (`aethor init stopped: <what went wrong>`) and `Run it again with -v for the details.`, and exits 1; `-v` adds the class of the error and its backtrace.

#### Workspaces

- A workspace pack needs only `.aethor/workspace.yml`: its name (`metadata.name`, which also names the containers and the network of its stack) and its services. `local.yml` (how the workspace runs on this machine: host tools per OS and the runtime manager under `host:`, the container runtime, the network and the profiles) comes from a default packaged with `aethor` until the pack has its own; `aethor init --eject` writes it to edit it and never overwrites a file. The pack `apiVersion` is `aethorframework.org/v1alpha1`.
- `aethor init REMOTE...` creates the pack with those services (without a remote it asks for the first one on a terminal), installs the host tools, writes `aethor.lock`, clones the repositories into `<product root>/<name>`, renders and starts the stack, initializes the projects on the first run and prints the apps portal URL. It reports in phases (`Workspace`, `This machine`, `Services`, `Containers`, `Projects`), one line each, with the detail only when a phase warns or fails, or with `-v`. It asks once for the host changes it needs (`--yes` accepts them, `--profile` picks the profile) and every run converges.
- `aethor add REMOTE` records an existing repository and runs `init`; `aethor add NAME` creates a service with `aethorify new` (installed with `gem install aethorify`).
- `aethor remove NAME` takes a service out of `workspace.yml`, stops and removes its container and renders the stack again. The clone stays unless `--delete`, which asks first (`--yes` accepts).
- `aethor sync` pulls every clone and initializes its project again; `aethor sync --fresh` purges the stack (named volumes stay), deletes the clones and clones and initializes them again, after asking.
- `services.skip` in `local.yml` leaves services out on one machine: they stay in the shared `workspace.yml` but are not cloned, rendered, initialized or checked there.
- A service in `workspace.yml` takes an optional `displayName` and `description`; they reach the service as `AETHOR_SERVICE_DISPLAY_NAME` and `AETHOR_SERVICE_DESCRIPTION` and name it in the apps portal.
- A workspace renamed in `workspace.yml` keeps working: `aethor up` and `aethor init` stop the stack of its former name, which holds the ports of the stack, before they start (its volumes stay), and `aethor doctor` reports such a stack.
- One durable product root per installation, checked by every command on a pack and relocated with `aethor init --rebind`, which also stops the stacks of the workspace bound before (their volumes stay). When the bound root no longer holds a workspace pack, `aethor init` moves the binding to the new workspace and says so. A product root under OS temporary storage, judged by where the directory really is, is refused.

#### Services

- A service can describe itself in an `aethor.yml` at its root (`kind: Service`, the [service schema](https://schema.aethorframework.org/service/v1.json), which `aethorify` writes): the development Dockerfile and mount point (`spec.build`), the port and health route (`spec.http`), the database engine (`spec.database.engine`; `none` leaves out `DATABASE_URL` and the wait for the database), and its name and description (`metadata.displayName`, `metadata.description`), which `workspace.yml` can override. Each setting has a default, so a service with no file still runs. A file the schema rejects stops that service from being rendered, with the reason.
- Workspace apps get a health check on Rails' `/up` route. `aethor up` waits for it, and project initialization runs `db:prepare` in the container once it is healthy.
- A `.ruby-version` written as `ruby-X.Y.Z` is read as `X.Y.Z`, for the mise install and for the `RUBY_VERSION` build argument of `Dockerfile.dev`.
- `aethor shell`, `exec`, `test` (RSpec in the application container) and `debug` take the application as their first argument, or use the checkout around the current directory, or the only application.

#### The stack

- A local reconcile engine renders a Docker Compose stack from the pack and starts it on Docker or Podman. `aethor plan` lists what would change (`-v` lists every resource), `aethor up` applies it after starting the stack, and `aethor status` shows the services in a compact table (`-v` adds every column and the observed resources).
- Modules for PostgreSQL, Redis, RabbitMQ, MinIO, Mailpit, Consul, Traefik, mkcert, Prometheus, Grafana, Jaeger and OpenTelemetry.
- The host tools come from the adapters the workspace uses (the container runtime, the TLS module, the runtime manager), so a pack lists under `host.tools` only extra ones, and `aethor doctor` names the adapter a missing tool is for.
- `aethor up` and `aethor init` start every service they can: a service whose image is unavailable or fails to build, and the services that depend on it, are left out and reported. A service declared in `workspace.yml` with no clone is named at the end of `aethor up`.
- Ingress adapters: routes are declared without ingress details and an adapter turns them into the ingress configuration. Community ships the Traefik adapter; its dashboard is served at `https://<ingress>.<domain>`.
- `aethor profile` lists the local pack profiles, and `aethor profile NAME` switches to one.
- Without `-v`, the error output of a failed step is printed under its status line, its first 3 and last 7 lines when it is long.

#### The apps portal

- `https://apps.<workspace>.localhost`, printed by `init`, `up`, `restart` and `status`: the active microservices and capabilities drawn as an interactive architecture graph, with links taken from the rendered Compose document and the module manifests (ingress routes, injected variables, `depends_on`, module dependencies). The graph can be zoomed, panned and rearranged, has three layout presets (layered, lanes, orthogonal) and a legend of roles and links. A sidebar lists the microservices, the capabilities that run and the available ones; PostgreSQL shows its connection settings as click-to-copy fields. The page uses the Aethor brand (logo, palette, Exo 2), has light and dark modes, and loads nothing from the network.

#### Doctor

- `aethor doctor` reports in four sections (the workspace, this machine, the containers and the services): one line for a section without problems, each problem on its own line under it, then the counts and one numbered list of next steps. `-v` prints every check with its id.
- Its checks include the pack and the profile, the host tools and the runtime, every image pinned in `aethor.lock` (on this machine or on its registry), an ingress without TLS, the stack of a former workspace name, services that are not cloned, each service's `aethor.yml` against the schema (and its API versions and required modules), and what `aethorify init` would still apply to an app or leaves alone because the app changed it (asked to `aethorify init --dry-run --json`, from `aethorify` 0.5.0).
- `aethor doctor --fix` lists what it can repair on this machine (install the missing host tools, start the container engine, write `aethor.lock`, trust the local HTTPS CA), asks once, applies it and checks again. `--yes` accepts without asking; without a terminal it lists the repairs and stops.

#### Install and extensions

- Per-user state (install preferences, locale, bootstrap marker, product root binding) in `${XDG_STATE_HOME:-~/.local/state}/aethor/`. Nothing is written inside the installed gem.
- `aethor self-update` updates aethor the way it was installed: `gem update` for RubyGems installs (`--check` only reports, and exits 1 when an update is available), `bundle update` for Bundler installs, and `git pull --ff-only` plus `bundle install` for development checkouts.
- `aethor implode` purges the platform Compose stack, prunes the build cache, removes the per-user state and data directories and prints the command that removes the program.
- `Aethor::Extensions`: gems that set `spec.metadata["aethor_extension"]` add commands, doctor checks, locales, configuration kinds, adapters and packages.
- Apache-2.0 license with a Contributor License Agreement, trademark policy and code of conduct.

### Notes

- Community is local-only.
- Runtime dependencies: `aethor-cli-kit`, `dry-validation`, `i18n`, `interactor`, `json_schemer`, `thor`, `tsort` and `tty-prompt`.
