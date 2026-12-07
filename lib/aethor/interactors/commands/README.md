# Command interactors

One organizer per verb, mirroring `cli/commands/`. `help` has none. Each runs steps from
`../steps/` in order and is the only interactor its Thor class calls.

- **Goes here:** the organizer of a verb.
- **Not here:** a step another verb could reuse (`../steps/<topic>/`).
