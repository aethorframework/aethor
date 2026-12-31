# CLI

Layer 1: what the user types. Thor classes read arguments and options, ask consent and call one
interactor per verb. `command.rb` is the base of every verb, `group.rb` a help section,
`public_contract.rb` the order of sections and verbs, `consent.rb`
the questions steps ask mid-sequence, `live/` a command that follows what it shows until Ctrl+C. The Thor shell in the palette and the detail help come from
`aethor-cli-kit` (`AethorKit::Cli`).

- **Goes here:** argument parsing, prompts, the `--yes` policy, help text.
- **Not here:** what a command does (`interactors/`) or domain logic (`pipeline/`, `workspace/`, `host/`).
