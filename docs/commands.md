# Commands

`aethor help` lists the commands and `aethor help COMMAND` describes one in a few lines, with examples.
This page holds the details those lines leave out. Every command takes `-v` (more detail) and `-w PATH`
(the product root, instead of the directory walk-up or `AETHOR_PRODUCT_ROOT`).

Output on a terminal uses the palette of the brand, in 24-bit color when `COLORTERM` says the terminal has
it and in the nearest of 256 colors otherwise. aethor asks the terminal for its background (OSC 11) to use
the deep shades on a light one; `AETHOR_THEME=dark` or `light` decides instead. `NO_COLOR` turns the colors
and the logo off, and `AETHOR_LOGO=truecolor` draws the logo in 24-bit color.

## When the workspace is busy

Two processes of aethor do not write one thing of a workspace at once. A verb that writes takes a lock for each
thing it writes, and a second verb that needs one of them fails at once, with exit 1, and says which one is busy and
which verb holds it:

```
Another verb holds the node cart of this workspace: aethor down cart (pid 4242). Run this one when it ends.
```

The locks are by level: the **definition** (`workspace.yml`, the profiles, `aethor.lock`, the active profile), the
**render** (what aethor generates from the definition), a **node** (the containers of one service) and a
**checkout** (the clone of one service). A shared lock lets other shared ones in; an exclusive one lets nothing in. So
verbs that do not write the same thing run together, and the others wait for each other by failing:

| Verb | Takes |
|---|---|
| `up APP`, `restart APP`, `rebuild APP` | the definition and the clone of APP shared; the node of APP and of what it depends on |
| `up`, `restart` (no APP) | the same for every service |
| `down APP` | the definition shared and the node of APP alone (stopping a database does not stop what depends on it) |
| `sync` | the definition shared; the clone of every service |
| `sync --fresh` | the definition shared; the render, every node and every clone |
| `add`, `remove` (a service) | the definition and the render; the node of the service and, with `--delete`, its clone |
| `init`, `add REMOTE` | the whole workspace |
| `profile NAME`, `doctor --fix` | the definition |

What runs together, for a `cart` that depends on `postgres`: `sync` with `down postgres`; `up cart` with `down pay`. What
does not: `up cart` with `down postgres` (starting `cart` takes `postgres`), and `profile NAME` with any verb that
reads the definition, which is every verb of the table.

- A verb takes the render only while it renders. After it, it asks again for the nodes the render may have added to
  the dependencies of APP.
- A question (`sync --fresh`, `remove --delete`, the consent of `init`) is asked before the verb takes its locks, so
  a person who has not answered yet blocks nobody.
- `status`, `logs`, `shell`, `exec`, `test`, `debug`, `plan`, `doctor`, `profile` with no name and `add --dry-run`
  take none: they read what is there.
- A process that ends, even one that is killed, lets its locks go. Nothing stale has to be cleaned. The lock files are
  in `.aethor/state/locks/`.
- There is no `--wait`: run the second verb again when the first ends. A process that runs `aethor` for the workspace
  (a job of an extension) takes the same locks and gets the same message.

## Workspace

### `aethor init [REMOTE...]`

Brings the workspace in the product root to the state its pack (`.aethor/`) declares. Every run
converges, so it is safe to repeat after editing the pack.

- **First**, it writes into `host.yml` the machine's choices it lacks, from the packaged defaults.
- **Without a pack**, it creates `.aethor/workspace.yml` from the sample, named after the product
  root's directory (`metadata.name`, and `<name>.localhost` as its domain), with the database and the
  API gateway on (the cache and the observability commented out), and `profiles/minimal.yml` (the
  database alone). With REMOTE arguments
  (`git@host:org/repo.git`), the sample's services are replaced by those repositories, each named after
  its repository, and init goes on. Without them it asks for the remote of the first service on a
  terminal (blank stops); without a terminal it stops with the command to run.
- **On an existing pack**, the remotes that are not listed yet are added.
- `workspace.yml` is the only file a pack needs: its services, domain, policy and capabilities. The
  machine's choices (runtime, runtime manager, ingress, DNS, TLS) are in `host.yml`, outside the pack.
  aethor runs nothing these files do not say: a `workspace.yml` without `capabilities` is refused
  (`capabilities: {}` runs none), and so is a `host.yml` that leaves one of those choices out.
  `--eject` writes the example variants the pack lacks, to start from, and stops. It never overwrites
  a file.
- **The phases**: the workspace (the local profile: `--profile`, else the stored one in
  `.aethor/state/profile`, else the one named `default`; a pack without `default` and with several
  profiles shows a menu), this machine (the missing host tools, `aethor.lock`), the services (the
  missing clones), the containers (one question for the host changes: start the container engine, trust
  the runtime manager's configs, install the local HTTPS CA; then render and start the stack) and the
  projects (initialized on the first run only; later, `aethor sync`). It
  ends with the apps portal URL and the next steps.
- When the container engine is unreachable, the start of the stack and the container steps of the
  projects are skipped: start the engine, then `aethor up` (and `aethor doctor` if checks fail), then
  `aethor sync` for the deferred project steps.
- `--yes` accepts every question. Ctrl-C at a question cancels with exit 0.
- Community binds one durable product root to the installation. A second product root is refused until
  `--rebind` moves the binding there. When the bound root no longer holds a pack, init moves the binding
  and says so.

### `aethor add NAME|REMOTE`

- With REMOTE (`git@github.com:acme/orders.git`), records the repository in `.aethor/workspace.yml`
  under its name (`orders`) and runs `aethor init`, which clones it and renders and starts the stack.
- With NAME, creates a new Rails API checkout in the product root, next to the other services, with
  `aethorify new` (install it with `gem install aethorify`), records it in `workspace.yml`, refreshes
  the Compose image when the stack is up. `--remote` sets the remote of the
  new repository (default: the namespace of the other services). It does not install the git hooks, run
  `aethor up` or create the remote repository.
- `--dry-run` reports what a new service would create, without writing anything.

### `aethor remove NAME`

Removes NAME from `.aethor/workspace.yml`, stops and removes its container (its volumes stay) and renders
the stack again. Without a running container engine it removes nothing from the engine and goes on.

- The clone stays unless `--delete`, which asks first (Enter means no). `--yes` accepts. Without a
  terminal and without `--yes`, nothing changes.
- To leave a service out on one machine only, list it in `.aethor/state/skip` instead, one name per
  line: it stays in the `workspace.yml` every machine shares, and is not cloned, rendered, initialized
  or checked here.

### `aethor sync`

Pulls the clones (fetch, pull, submodules), initializes their projects again (dependencies, hooks,
containers). It does not clone missing services (`aethor init` does), and
it does not change the capability versions or `aethor.lock`.

- `--fresh` purges the stack of the workspace (`compose down --rmi local`; named volumes stay), deletes
  the clones, clones and initializes them again. It asks first (Enter means no); `--yes` accepts, and
  without a terminal and without `--yes` it stops with nothing deleted. The active profile and the
  locale stay; the host tools are not uninstalled.

### `aethor migrate`

Writes aethor's packaged defaults where the files lack what a workspace needs to run, since aethor
refuses to run without them, and renames what the services still name as an earlier release did. It
says each change; `--dry-run` only says them. `aethor init` writes those defaults too.

- `workspace.yml`: the sections it lacks, written line by line so its comments stay: `network`
  (`<metadata.name>.localhost` as its domain), `policy` and the example's `capabilities`, which it
  names, to keep what runs.
- `host.yml`: the host's choices it does not make (`runtime`, `runtime_manager`, `ingress`, `dns`,
  `tls`).
- In each service's `aethor.yml`: `spec.build.dockerfile` becomes `spec.build.file`. Commit it in each
  service.

A pack that still has the `.aethor/local.yml` of an earlier release is refused: the `aethor migrate`
of aethor 0.10.2 moves it to `host.yml`, `workspace.yml`, `profiles/` and `.aethor/state/skip`.

## Runtime

### `aethor up [APP]`

`up`, `down`, `restart` and `logs` take as APP a service of `workspace.yml` or a capability the stack runs: by its
Compose service (`postgres`) or by what it provides (`database`). A capability several modules provide
(`tracing`) asks for one of them by name, and a service of `workspace.yml` wins over a capability of the same name.
A name that is neither is refused with the services of `workspace.yml` and those of the stack. `rebuild`, `shell`,
`test` and the other commands that act on the code of a service take only a service.

Renders the Compose stack and starts every service, then applies the reconcile plan (`aethor plan`):
pending migrations and image roll-outs. With APP, starts only that service, without the plan. Without
APP, inside a service checkout, that service is started instead of the whole stack. It starts only the
services that have a clone: a service of `workspace.yml` that is not cloned is named in a warning at the
end (`aethor init` clones it), then the URL of the apps portal. `aethor restart` ends with the portal URL too; `aethor status` shows it in its header.

### `aethor down [APP]` and `aethor restart [APP]`

Stop or restart every service, or APP. Without APP, inside a service checkout, that service. `restart`
renders the stack first, so the apps portal is up to date.

`aethor down --remove` also removes the containers (`compose down --remove-orphans` for the whole stack,
which removes its network too; the container of APP with APP). The volumes stay. A start reuses stopped
containers as they are, so this is the way out when one of them points to a network that no longer
exists, as `aethor doctor` reports.

### `aethor status [APP]`

Without APP, one frame: a header with aethor's version, the workspace and its profile, and the addresses
of the host and of the workspace's portal; then a table of what the host runs for every workspace (only
when an extension adds it) and a table of the workspace, a led on each row, with every service of
`workspace.yml` and of the stack (`Not created` for one with no container yet); then a line for each
problem with the command that fixes it (`Run: aethor up`). A service built here shows `built` and the
first 8 of its image id. In a terminal the frame follows the workspace: it is read again every 2 seconds
and drawn in place, with `live · Ctrl+C · <time>` under it, until Ctrl+C, which leaves the last frame and
exits 0; a resize draws it again at once. `--static`, a pipe or a file, or APP print it once, with the exit
code as before. With APP, the table of that service alone. The current directory is not used
to infer APP. With `-v` the tables show every column, and without APP it also prints the reconcile
target, the observed state of each resource and the service catalog of the discovery module when
discovery is on.

### `aethor logs [APP]`

Follows the logs of every running service, or of APP (the current directory is not used to infer it).
`--no-follow` prints them once.

### `aethor rebuild [APP]`

Builds the image of APP again and recreates its container (`build`, then `up --force-recreate`),
whatever the Gemfile says. APP defaults to the checkout around the current directory, or to the only
service. The stack must be running.

### `aethor profile [NAME]`

Without NAME, lists the profiles of the pack, the one named `default` first, then the others
alphabetically, with the active one marked. `default` is what `workspace.yml`'s capabilities run and
each `.aethor/profiles/<name>.yml` is a variant of it. With NAME, activates it: the choice is
stored in `.aethor/state/profile` (ignored by git) and `aethor.lock` is written again. A variant that
turns off a capability a service it keeps relies on (`spec.database` or `spec.requires` of its
`aethor.yml`) is refused, naming both. It does not provision the workspace; `aethor init` does.

### `aethor plan`

Resolves the pack for the local configuration and prints the reconcile actions `aethor up` would apply
(stack start, migrations, image roll-outs), or why they cannot be evaluated. Nothing above the summary
means nothing would change. `-v` prints every resource and its observed state; `--profile` evaluates
another profile.

## Applications

`APP` is a service of `workspace.yml`. When it is left out, it is the checkout around the current
directory, or the only service.

### `aethor shell [APP] [COMMAND...]`

An interactive shell in the container of APP: `bash`, or the command after APP (or after `--`). Needs a
terminal on stdin and stdout.

### `aethor exec [APP] COMMAND...`

A command without a terminal in the container of APP. The first argument is APP when it names a service.
Put the command after `--` when it has options of its own. Ctrl-C stops it (exit 130).

### `aethor test [APP] [ARGS...]`

The RSpec suite of APP in its container (`db:prepare`, then `bundle exec rspec` on the Compose network),
through the helper script `aethorify init` installs. With arguments, only those spec paths and RSpec
flags. The stack must be running. Ctrl-C stops it (exit 130).

### `aethor debug [APP] [COMMAND...]`

The debugging console of APP in its container: `bin/rails console` for Rails, or the command after APP.
Needs a terminal. Only Rails services are supported.

## General

### `aethor doctor`

Checks the workspace (`workspace.yml`, the variants, what the files lack, a `local.yml` of an earlier
release, the active profile and its modules), this machine
(host tools, the local HTTPS CA, `aethor.lock`), the containers (engine, images) and the services (the
ones of `workspace.yml` that are not cloned, their clones, what `aethorify` and `aethor.yml` say). One line per part, the problems under it, then the next
steps, each once. `-v` prints every check with its id.

The containers part also says what is behind the render (a warning, the next step `aethor up`): the render
itself, when one of what it is made from moved since (`workspace.yml`, the profile and the variants, an
`aethor.yml`, `aethor.lock`, `host.yml`, or the version of aethor or of an extension), and each container
whose configuration hash (`com.docker.compose.config-hash`) is not the one the render gives its service
now. A runtime whose Compose cannot say the hashes (Podman's) is not checked. `aethor status` shows the
same: a red led on the row of the container and a line under the tables.

`--fix` also lists what aethor can repair on this machine (install the missing host tools, start the
container engine, write `aethor.lock`, trust the local HTTPS CA, for which the OS may ask for a
password), asks once, applies it and checks again. `--yes` accepts. Upgrade host tools with your package
manager, then run `aethor doctor --fix` to record the new versions in the lock.

After a rename of `metadata.name`, the containers part also reports:

- containers on a network the stack no longer has, which cannot start again (an error; the next steps
  are `aethor down --remove`, then `aethor up`);
- what the former name left: the images built for this product root under it and the databases of the
  workspace's services under it. `--fix` lists them and asks again before it deletes them (Enter is no;
  `--yes` accepts);
- the volumes of the former name recorded in `aethor.lock`, with the command that deletes them. aethor
  never deletes them: another workspace on the machine may have that name.

### `aethor help [COMMAND]`

Without an argument, the command catalog. With a command, its description, examples and options. With
an extension namespace, its commands.

### `aethor self-update`

- RubyGems install: compares each package (those of installed extensions first, then aethor) with the
  latest stable release and runs `gem update` with the gem command of the running Ruby. When that Ruby
  is managed by the runtime manager (mise), its reshim runs afterwards. When the gem directory is not
  writable, use a Ruby installed under your home directory.
- Bundler install: changes nothing and prints the `bundle update` command to run.
- Development checkout: `git pull --ff-only`, then `bundle install`.
- `--check` only reports: exit 1 when an update is available, 0 otherwise. Nothing runs in the
  background. The host tools of the pack are upgraded with your package manager.

### `aethor implode`

Purges the platform Compose stack when it can (`compose down --rmi all --volumes`), prunes the BuildKit
cache (informational, never stops), then deletes the per-user state directory
(`${XDG_STATE_HOME:-~/.local/state}/aethor`: install preferences, locale, bootstrap marker and the
installation binding), the per-user data directory (`${XDG_DATA_HOME:-~/.local/share}/aethor`) and the
per-user configuration directory (`${XDG_CONFIG_HOME:-~/.config}/aethor`, the host's file). It never removes the
program: it ends with the command that does (`gem uninstall ...`).

It does not uninstall host tools, delete packs or clones, purge the Compose files of the services or
prune their build history; `aethor sync --fresh` and the other workspace and runtime commands do that
for the workspace. A missing pack or runtime skips the purge and still deletes the directories. A
partial failure warns and goes on. `--force` / `-f` is accepted and does nothing.
