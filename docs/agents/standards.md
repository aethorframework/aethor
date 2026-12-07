# Standards

Rules for changing aethor. Read this before writing code, locales or specs. How the gem is built is in
[`../architecture.md`](../architecture.md); the task checklists are in [`../workflows/`](../workflows/README.md).

## Lint and style

- RuboCop (the Shopify style, with the performance, rake, rspec and thread-safety plugins) and Reek run
  at their **default strict configuration**. Fix an offense in the code or the spec. Never relax a cop
  in `.rubocop.yml` or `.reek.yml`, and never add `# rubocop:disable` or `# :reek:`. `.reek.yml` only
  excludes paths.
- Run Reek with a path: `bundle exec reek .`. Without one it reads stdin and checks nothing.
- One concern per class and per method. If a method needs a comment to separate two parts, split it.
- Public methods and classes carry a YARD comment with `@param`, `@return` and `@raise` when they apply.
- `# frozen_string_literal: true` on every Ruby file.
- Files load with `require_relative`. Keep each file's requires to what it uses.
- Thread safety is linted (`rubocop-thread_safety`): no module-level mutable state. Process-wide
  registries live in a holder object, as `Aethor::Extensions::State` does.

## Terminal style

- The palette, the logo, the report writer, the spinners and the help layout belong to `aethor-cli-kit`.
  Change them there, never in `aethor` or `aethorify`: a copy here drifts from the other tool.
- `aethor` supplies only its version and its words (`lib/aethor/support/kit.rb`, `config/locales/support/kit/`).
- A change in the kit that alters output is a breaking change for the characterisation fixtures. Take the
  new version here in its own change and review the fixture diff; do not regenerate it blindly.
- The kit is taken from RubyGems (`~> 0.x` in `aethor.gemspec`). To try an unreleased kit, point the
  `Gemfile` at a checkout with `path:` for that branch only; `bin/sandbox build` builds such a gem first.

## Locales

- Every user-visible string is an `I18n.t` key in `config/locales/`, in the directory that mirrors
  the file using it: `lib/aethor/interactors/steps/workspace/seed.rb` reads
  `config/locales/interactors/steps/workspace/seed/en.yml`, and its keys start with
  `interactors.steps.workspace.seed`.
- A class declares `SCOPE = "interactors.steps.workspace.seed"` (its own path) and reads
  `translate(:key)`; Thor descriptions use `I18n.t("cli.commands.<group>.<verb>.desc")`. Strings that
  several files print stay with their owner; the files that borrow them are listed under
  `shared_scopes` in `dev/mirror_allowlist.yml`, with the reason.
- `spec/package/locale_mirror_spec.rb` fails on a locale file with no lib file at its path, a `SCOPE`
  or a literal `I18n.t("...")` key with no translation, and a borrowed scope that is not listed.
- Quote a key that YAML reads as a boolean: an unquoted `yes:` is `true` and shows as a missing
  translation. Write `"yes":`.
- Help text is brief. Detailed output appears only with `-v`.

## Specs

- Specs mirror paths: `lib/aethor/pipeline/lock/engine.rb` is specified in
  `spec/aethor/pipeline/lock/engine_spec.rb`. Packaging and boundary specs live in `spec/package/`.
  RuboCop's `RSpec/SpecFilePathFormat` ties the path to the class the spec describes, so when one
  lib file defines several classes, the spec describes the class its path spells and nests the others.
- `spec/package/layout_mirror_spec.rb` enforces it. A spec with no lib file at its path fails. Every
  command, interactor, adapter and stage `engine.rb` needs its spec. Any other lib file without a spec
  must be listed under `unmirrored` in `dev/mirror_allowlist.yml`; that list only shrinks, so a new
  file comes with its spec, and a file that gets one leaves the list.
- `spec/package/command_mirror_spec.rb` holds the command mirror: every verb has its Thor class, its
  interactor, both specs and both locale files at the same path, and `interactors/commands/` has no
  other file. `spec/package/locale_mirror_spec.rb` holds the locale mirror: a locale file sits at the
  path of the lib file that uses it, and a `SCOPE` is its own path unless `shared_scopes` in
  `dev/mirror_allowlist.yml` says why not.
- `spec/package/layout_directories_spec.rb` holds the directories: every directory under
  `lib/aethor/` (except template assets) has a `README.md`, and the top level holds only what
  `lib/aethor/README.md` names. A new directory comes with its README; a new top-level directory is a
  decision for `docs/architecture.md`.
- A new behaviour comes with a spec that fails without it.
- Use temporary directories and the real classes. Doubles only where the real one would run a process,
  touch the network or need Docker or Podman. `spec/support/` holds the shared contexts (isolated state
  home, seeded pack, terminal output).
- One expectation per example. `aggregate_failures` is on by default in `spec_helper.rb`; do not add it
  by hand.
- Specs run in random order. A spec that passes only in one order is a bug.
- Every example group (`describe`, `context`, shared groups) opens with its definitions in this order,
  one blank line between sections:
  1. `include` lines, together.
  2. `subject`.
  3. `include_context` lines, together.
  4. One-line `let` and `let!`, together, with no blank line between them.
  5. Block `let` and `let!` (several lines), a blank line between each.
  6. One-line `def`, a blank line between each.
  7. Block `def`, a blank line between each.
  8. `before`, then `around`, then `after`: always `do ... end` blocks, even a one-liner, a blank line
     between each.

  The examples and nested groups follow. A comment above a definition moves with it. The rspec skill
  (`scripts/reorder_spec_definitions.rb`) applies the order to every `*_spec.rb`; run it from the
  repository root, then RuboCop.
- A spec that starts a Thor command class passes the command name explicitly
  (`start(%w[profile minimal])`). Without it, Thor reads the argument as a command name and may `exit 1`,
  which ends the RSpec process without a failure.

## Adapters

- The knowledge of a tool (Traefik labels, Homebrew commands, mise, Lefthook, Docker, Podman) lives in
  its adapter under `lib/aethor/adapters/`, found through `Aethor::Adapters::Registry`. Code that works
  with "an ingress" or "a package manager" asks the adapter and never names the tool.
- No vendor name appears outside the adapters, not even in a comment: `spec/package/vendor_boundary_spec.rb`
  fails on any module name of `modules/` or host tool found in `lib/` or `config/locales/` outside
  `adapters/`. A string a person reads that names the tool interpolates it from the adapter
  (`display_name`, `module_name`, `command`); a module name the pipeline needs comes from the default
  adapter of its capability (`Aethor::Adapters::Registry.default_adapter`).
- A new adapter implements the full contract documented on its kind (see
  [adding an adapter](../workflows/adding-an-adapter.md)) and has a spec that includes the shared
  examples of its kind (`spec/support/adapter_contracts/`). Every catalog module has a capability
  adapter (`adapters/capabilities/<capability>/<tool>.rb`), and the first built-in adapter of a kind
  is its default.
- What Aethor may ask an adapter beyond its contract is an optional hook, called through
  `Aethor::Adapters::Hooks`, so an adapter written against the contract alone keeps working.

## Public files and the boundary of this edition

- `spec/package/forbidden_terms_spec.rb` scans packaged files, tracked specs, scripts, workflows and the
  documents. It fails on names of other editions and their commands. A maintainer can add private
  patterns in a git-ignored `.forbidden_terms` file. When a name trips it, use neutral wording
  ("extension", "decision", "accepts") instead of the term.
- Do not name a command that belongs to an extension in code, locales or docs here.
- The `Aethor::Extensions` API and the pack formats are public: keep them backward compatible, or note
  the break in `CHANGELOG.md`.

## Files never edited by hand

| File | Why | What to change instead |
|---|---|---|
| `MANIFEST` | The audited package list | Run `script/generate_manifest`; `--check` verifies it |
| `aethor.lock` of a workspace | Pinned images, generated | `aethor` regenerates it; it is not part of this repository |
| `vendor/` | Vendored gems and third-party builds | Update the dependency, not the copy |
| Third-party builds in `lib/aethor/pipeline/rendering/workspace_apps/templates/` (fonts, icons) | Vendored as published | Replace with a newer official build and keep its licence |

## Patterns to avoid

- **Bulk renames and moves without checking.** A script that rewrites paths or constants has left
  `require_relative "."` behind and has renamed a generator's own class into a CLI class, which broke
  the generator only in a real app. After a bulk change: `grep -rn 'require_relative "\."' lib`, check
  the generators separately, and run a real command in `bin/sandbox`.
- **Moving a file by copy.** Use `git mv` so history stays.
- **Putting a tool's knowledge in a shared file.** Editing a shared registry to add a tool is a sign
  the code is in the wrong place.
- **Using the same word for different things.** "Capability" is what a module provides
  (`database`, `ingress`). Do not use it for anything else. One term per concept.
- **Naming another edition's command or concept** in this repository. See the section above.
- **Editing with a shell script containing Ruby `#{}` inside `ruby -e '...'`.** Ruby interpolates the
  text inside the script and the edit silently does not happen. Use an editor or the file tools.
- **Rewriting a file from a filtered view.** A view without comment lines drops the YARD comments, and
  Reek reports the module as undocumented. Read the whole file first.

## Language and documents

- Code, comments, commit messages, `CHANGELOG.md`, `CONTRIBUTING.md`, the README and these docs are in
  English.
- A public behaviour change adds a line under `## [Unreleased]` in `CHANGELOG.md`.
- `docs/architecture.md` and the README describe the code as it is. Change them in the same commit as
  the behaviour.
