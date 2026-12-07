# Adding or changing a command

A command is three small files: the Thor class, the use case and the help text. The user-facing name
and flags are public: changing one of an existing command is a breaking change.

1. **The Thor class.** Create `lib/aethor/cli/commands/<group>/<verb>.rb`, a subclass of
   `Aethor::Cli::Command` with `desc`, `long_desc long_help(SCOPE)` and its options. Keep it thin: it resolves
   arguments and calls `run_interactor`. Copy `cli/commands/local/up.rb` for a command that starts
   something, or `cli/commands/app/shell.rb` for one that takes an application. The groups
   (`workspace`, `local`, `app`, `root`) are the files `cli/commands/<group>.rb`; the command loader
   discovers the verbs by directory, so there is no list to edit.
2. **The use case.** Create `lib/aethor/interactors/commands/<group>/<verb>.rb`, a subclass of
   `Aethor::Interactors::Base`: the one organizer of the verb. It runs its steps with
   `Step.call!(context)` (or `include Interactor::Organizer` for a fixed list), and the steps live in
   `lib/aethor/interactors/steps/<topic>/`, each with a `SCOPE` and a `call`. A verb that is a single
   action can do the work itself. Fail with `context.fail!(error: ...)`; stop quietly with `halt`.
   A question that depends on an earlier step goes through `consent` (`cli/consent.rb`), not through
   Thor. Domain logic goes to `pipeline/` (a stage), `workspace/` or `host/`, not into the class.
3. **Order in the help.** Add the verb to `DISPLAY_ORDER` in `lib/aethor/cli/public_contract.rb`;
   verbs not listed follow alphabetically.
4. **Help and messages.** Add `cli.commands.<group>.<verb>.desc` (one line), `long_desc` (what the
   command does, at most three lines at 80 columns) and `examples` (a list, one command line each)
   under `config/locales/cli/commands/<group>/<verb>/en.yml`, and the strings of the use case (when it
   prints) under `config/locales/interactors/commands/<group>/<verb>/en.yml`. The details go to
   [`docs/commands.md`](../commands.md); the characterisation spec fails on a longer description or a
   missing `Examples:` block.
5. **Specs.** The Thor class in `spec/aethor/cli/commands/<group>/<verb>_spec.rb`, the use case in
   `spec/aethor/interactors/commands/<group>/<verb>_spec.rb`, mirroring the paths.
   `spec/package/command_mirror_spec.rb` fails when one of these files, or the interactor, is missing.
   `spec/aethor/cli_spec.rb` and `spec/aethor/cli/public_contract_spec.rb` fail when the public command
   list changes: update them on purpose.
6. **Run it from the sandbox**, not from the checkout: [`bin/sandbox`](trying-the-packaged-gem.md).
7. **Manifest and docs.** Run `script/generate_manifest`. Document the command in `README.md`
   ("Commands"), in `docs/commands.md` and under `## [Unreleased]` in `CHANGELOG.md`.

A command must work with whichever adapter the workspace chose: it never names a tool. If it needs to
know about one, ask the adapter.
