# Agent context for aethor

aethor is a Ruby gem: the `aethor` CLI of the Community edition, which runs a set of Rails API
microservices as one local ecosystem. It reads a workspace pack (`.aethor/`), resolves modules
(PostgreSQL, Redis, Traefik...), renders Docker Compose and keeps the stack running. This file is the
index; the detail is in `docs/`.

## Commands

```bash
bundle exec rspec
bundle exec rubocop
bundle exec reek .                # with a path: without one it checks nothing
script/generate_manifest          # after adding or removing a packaged file (--check verifies)
bin/sandbox build                 # build the gem from this checkout (and the path: gems of the Gemfile) and install it in the sandbox
bin/sandbox env                   # exports that put the sandbox install first: eval "$(bin/sandbox env)"
bin/bump X.Y.Z|patch|minor|major  # version, CHANGELOG, README pins, Gemfile.lock; then commit and tag vX.Y.Z
ruby -Ilib -Ivendor dev/load_every_file.rb   # every lib file loads alone
ruby dev/move.rb --dry-run FROM TO           # move lib/aethor files with their specs, locales and requires
bundle exec ruby dev/dead_code/report.rb     # dead code report; reviewed exceptions in dev/dead_code/keep.yml
```

RSpec, RuboCop and Reek must pass with zero failures and offenses before a change is done. The gem
ships only the files `MANIFEST` lists, so a new file under `lib/`, `modules/`, `compose/`, `config/` or
`examples/` needs the manifest regenerated.

## What to read, and when

| Before you... | Read |
|---|---|
| Touch anything and do not know where it lives | [`lib/aethor/README.md`](lib/aethor/README.md) (the map; every directory has its own README), then [`docs/architecture.md`](docs/architecture.md) |
| Write or review code, locales or specs | [`docs/agents/standards.md`](docs/agents/standards.md) |
| Do a task that comes back (add a command, a module, an adapter, a doctor check; try the gem; release) | [`docs/workflows/`](docs/workflows/README.md): one document per task, with an index |
| Need the guide for contributors (CLA, releasing setup) | [`CONTRIBUTING.md`](CONTRIBUTING.md) |
| Need what the user sees | [`README.md`](README.md) |

## Rules that decide what is a bug

- A user-facing name stays: command names, flags, output, `workspace.yml`, the pack files, `aethor.lock`
  and the extension API (`spec.metadata["aethor_extension"]`, `Aethor::Extensions`). Changing one is a
  breaking change and goes in `CHANGELOG.md`.
- Community is local-only and binds one product root per OS user. Public files must not name any other
  edition or its commands: `spec/package/forbidden_terms_spec.rb` fails on them. Use generic wording
  such as "extension".
- Interchangeable tools (the tool of each capability, package managers, runtime managers, VCS, hook
  managers, container runtimes) are adapters in `lib/aethor/adapters/`, found through
  `Aethor::Adapters::Registry`. No vendor name appears outside them, not even in a comment:
  `spec/package/vendor_boundary_spec.rb` fails on one.
- The layout is checked: commands, interactors, specs and locales mirror each other
  (`command_mirror_spec`, `layout_mirror_spec`, `locale_mirror_spec`), and every directory of
  `lib/aethor/` has a README (`layout_directories_spec`). A new directory comes with its README.
- RuboCop and Reek stay at their strict defaults. Fix the code or the spec; never relax a cop or add a
  suppression comment.
- Every user-visible string is an `I18n.t` key in `config/locales/`, not a literal in Ruby.
- Specs mirror `lib/aethor/` under `spec/aethor/`. Use temporary directories and the real classes;
  doubles only where the real one would run a process, touch the network or need Docker.
- Moves use `git mv`. After a bulk rename, `grep -rn 'require_relative "\."' lib`, then run a real
  command from `bin/sandbox`: the suite has missed broken constants before.
- `MANIFEST` is generated: never edit it by hand.
