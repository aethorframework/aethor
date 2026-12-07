# Commands

One Thor class per verb, in the directory of its help section: `workspace/`, `local/`, `app/`, `root/`.
`<group>.rb` next to each directory is the section itself. Every file here has an interactor at the
same path under `interactors/commands/`, a spec and a locale file (`spec/package/command_mirror_spec.rb`).

- **Goes here:** a new verb (see `docs/workflows/adding-a-command.md`).
- **Not here:** shared prompts and argument resolution (`../concerns/`).
