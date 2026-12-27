# aethor

The Community edition of Aethor Framework: a CLI that runs a set of Rails API microservices as one local ecosystem. You describe the services and the shared infrastructure (database, ingress, TLS, observability, messaging) in a workspace pack, and `aethor` clones the repositories, renders a Docker Compose stack and keeps it running.

Community is **local-only** and covers one workspace per installation.

## Requirements

- Ruby, at the version in `.ruby-version`.
- A container engine with Compose: Docker or Podman.
- Installed with the gem: [`aethor-cli-kit`](https://rubygems.org/gems/aethor-cli-kit) (the look of the terminal) and [`aethor-design-system`](https://rubygems.org/gems/aethor-design-system) (the logo, the typeface and the palette of the apps portal).
- [`aethorify`](https://rubygems.org/gems/aethorify), only for `aethor add NAME` (a new service). It is installed on its own and is not a dependency of this gem:

  ```bash
  gem install aethorify
  ```

  Without it, `aethor add NAME` stops with a message before it touches anything. Every other command works without it.

`aethor init` installs the host tools the workspace needs: those of its container runtime (Docker or Podman), of its TLS module (`mkcert`) and of its runtime manager (`mise`), which the adapters `host.yml` chooses declare.

## Install

```bash
gem install aethor
```

## Quick start

From the directory that will hold your services:

```bash
aethor init git@github.com:acme/cart.git   # create .aethor/, install tools, clone, start
aethor status                              # show what is running
aethor shell                               # a shell in the only app (or name it: aethor shell cart)
aethor doctor                              # check the workspace, this machine, the containers and the services (--fix repairs this machine)
```

Without a remote, `aethor init` creates `.aethor/` and asks for the remote of the first service on a terminal (blank stops); without a terminal it stops and says which command to run. Add a service later with its remote, or create a new one by name. Every service is cloned into the product root, as `<product root>/<name>`:

```bash
aethor add git@github.com:acme/orders.git   # an existing repository
aethor add billing                           # a new Rails API service, created with aethorify
aethor remove billing                        # out of the workspace; the clone stays unless --delete
```

To leave a service out on this machine only, list it in `.aethor/state/skip`, one name per line (the state directory is not shared): it is not cloned, rendered, initialized or checked here, and `doctor` and `init` name it.

## What the pack describes

The first `aethor init` writes `.aethor/workspace.yml`, named after the product root's directory (its `metadata.name`, and `<name>.localhost` as its domain), with the database and the API gateway (the cache and the observability are there, commented out), and the example variant `profiles/minimal.yml` (the database alone). `aethor init --eject` writes the example variants a pack lacks, and never overwrites a file. The machine's own choices live outside the pack, in `$XDG_CONFIG_HOME/aethor/host.yml`:

| File | Purpose |
|---|---|
| `workspace.yml` | The name of the workspace (`metadata.name`, which also names its containers and network), the services (name, repository, branch) that make it up, its `network.domain` and `policy`, and its `capabilities`: each one's contract (`engine`, the major `version`) and what the default profile runs (`module`, `version`, `resources`). After a rename, `aethor up` stops the stack of the former name, whose volumes stay |
| `profiles/<name>.yml` (optional) | A variant of the default profile (`kind: Profile`): it names only what differs. A map it names is resolved key by key, `false` turns a capability or a service off, and it may set `network.domain` and `policy`. The contract is checked on what it resolves to, and `aethor profile NAME` refuses a variant that turns off a capability a service it keeps relies on |
| `host.yml` (outside the pack) | What this machine chose: the container runtime, the runtime manager, the ingress (and its version), the DNS, the local TLS, the static hosting, the package manager and the locale. `aethor init` writes the choices it lacks from the defaults packaged with `aethor`; a workspace does not run on a `host.yml` that leaves one of the runtime, the runtime manager, the ingress, the DNS or the TLS out |

aethor runs nothing these files do not say: a `workspace.yml` without `capabilities` is refused (`capabilities: {}` runs none), and so is a `host.yml` that leaves a choice out. `aethor init` and `aethor migrate` write the defaults packaged with `aethor` into the files, and `aethor doctor` names what they still lack. A pack of an earlier release that still has `.aethor/local.yml` is refused: install aethor 0.10.2 and run its `aethor migrate` (`--dry-run` to see the plan), which moves it to `host.yml`, `workspace.yml`, `profiles/<name>.yml` and `.aethor/state/skip`. See [`docs/migrating-to-0.10.md`](docs/migrating-to-0.10.md).

Infrastructure comes from modules. This gem ships PostgreSQL, Redis, RabbitMQ, MinIO, Mailpit, Consul, Traefik, mkcert (local TLS), Prometheus, Grafana, Jaeger and an OpenTelemetry collector. `aethor plan` shows what would change, and `aethor up` starts the stack and applies it. Run `aethor init` again after editing the pack.

A service is a Rails API application with a development image: the file its `aethor.yml` names (`spec.build.file`, with the stage to build in `spec.build.target` for a multi-stage image), else the first of `Dockerfile.dev`, `Containerfile.dev`, `dev.dockerfile` and `dev.containerfile` it has (`aethor doctor` says which it builds when there are several). What the image starts is its own concern. [`aethorify`](https://rubygems.org/gems/aethorify) creates and converts apps that follow these conventions, but `aethor` does not require it.

A service can describe itself in an `aethor.yml` at its root (`aethorify` writes one). It is optional: without it a service gets the defaults. With it, `aethor` takes the service's development image (`spec.build.file`), mount point, port, health route and database engine from the file (`spec.build`, `spec.http`, `spec.database`), and its name and description (`metadata.displayName`, `metadata.description`) for the apps portal and `AETHOR_SERVICE_DISPLAY_NAME`/`AETHOR_SERVICE_DESCRIPTION`; a `displayName` or `description` of the service in `workspace.yml` overrides them. `aethor doctor` checks the file against the [schema](https://schema.aethorframework.org/service/v1.json), its `metadata.name` against the key of the service in `workspace.yml`, its API versions against the OpenAPI documents of the service, and its `spec.requires` against the modules of the workspace. A file the schema rejects stops that service from being rendered, with the reason.

## Commands

Every command is typed right after `aethor` (`aethor up`, `aethor test`), and each has one name. Run `aethor help` for the full list, and `aethor help COMMAND` for one command and its examples; [`docs/commands.md`](docs/commands.md) has the details. The help groups them like this:

| Section | Commands |
|---|---|
| Workspace | `init`, `add`, `remove`, `sync`, `migrate` |
| Runtime | `up`, `down`, `restart`, `status`, `logs`, `rebuild`, `profile`, `plan` |
| Applications | `shell`, `exec`, `test`, `debug` |
| General | `doctor`, `help`, `self-update`, `implode` |

An application is named by the first argument (`aethor shell cart`, `aethor test cart spec/models`, `aethor restart cart`). `shell`, `exec`, `test`, `debug` and `rebuild` otherwise use the checkout you are in, or the only application of the workspace. `up`, `down` and `restart` otherwise use the checkout you are in, or the whole stack. `status` and `logs` show every service unless you name one. `aethor --version` prints the installed version.

Global options: `-v` for detailed output, and `-w PATH` to point at a product root other than the current directory (or set `AETHOR_PRODUCT_ROOT`).

## The workspace binding

Community binds one durable product root to each OS user. The first successful `aethor init` (or the first workspace operation) claims it, and it is stored in `${XDG_STATE_HOME:-$HOME/.local/state}/aethor/community-installation.yml`. A second, different product root is refused until you move the binding with `aethor init --rebind` in the workspace that should own it. Temporary directories are refused.

## Updating

`aethor self-update` updates aethor the way it was installed:

- Installed with `gem install`: it compares each package with the latest stable release and runs `gem update` with the gem command of the running Ruby (packages added by installed extensions first, then `aethor`). When that Ruby is managed by mise, `mise reshim` runs afterwards. If the gem directory is not writable, use a Ruby installed under your home directory (for example with mise or rbenv).
- Managed by Bundler: nothing changes; it prints the `bundle update` command to run.
- A development checkout: `git pull --ff-only`, then `bundle install`.

`aethor self-update --check` only reports, and exits 1 when an update is available. Nothing runs in the background.

## Where aethor keeps its files

| What | Where |
|---|---|
| Per-user state: install preferences, locale, bootstrap marker, installation binding | `${XDG_STATE_HOME:-~/.local/state}/aethor/` |
| Rendered Compose files and TLS material of a workspace | `render/` inside the product root |
| The workspace pack | `.aethor/` inside the product root |
| Cloned services | `<product root>/<name>`, one directory per service in `workspace.yml` |

Nothing is written inside the installed gem.

`aethor implode` purges the platform Compose stack, prunes the BuildKit cache, and removes the per-user state and data directories (which also releases the workspace binding). It never removes the program, the workspace pack, the cloned repositories or host tools. It ends by printing the command that removes the program, for example `gem uninstall aethor`.

## Extensions

A gem can extend Aethor by setting `spec.metadata["aethor_extension"]` to a require path. After boot, Aethor requires that path, and the file registers its additions with `Aethor::Extensions.register(name) { |extension| ... }`. The extension can add command directories (`commands_path`), doctor checks (`doctor_checks`), locale files (`locales`), provider adapters (`adapters`), configuration kinds (`configuration_kind`), gems updated by `aethor self-update` (`packages`), named policies (`policy`), YAML files of `.aethor/` it owns (`pack_files`) and directories of static files that `aethor up` serves at their own subdomain (`static_sites`). It can also read the services of the workspace, with their checkout and API versions, through `Aethor::Extensions::Services.for`. A configuration file that no installed extension owns is reported as not supported by this installation.

## Development

```bash
bundle install
bundle exec rspec
bundle exec rubocop
bundle exec reek .
script/installed_gem_acceptance   # builds and installs the gem in a temporary directory
```

The package file list is explicit. After adding or removing a packaged file, run `script/generate_manifest` and commit `MANIFEST`. Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a pull request.

## Contributing

Contributions need the [CLA](CLA.md), and everyone follows the [Code of Conduct](CODE_OF_CONDUCT.md). Report security issues privately to <dev@aethorframework.org>.

## License

Licensed under the [Apache License 2.0](LICENSE.txt). "Aethor", "Aethor Framework" and the Aethor logo are trademarks of Aethor Framework and are not covered by the license; see [NOTICE](NOTICE) and [TRADEMARKS.md](TRADEMARKS.md).
