# Report

What the reports of `aethor doctor` and `aethor init` share: `steps.rb` writes the numbered next steps and
the plain lists that close them. The lines themselves (the status column, items wrapped to the terminal,
the accent and bold) are written by `AethorKit::Report::Writer` from `aethor-cli-kit`.

- **Goes here:** how a report line reads, for any command that reports in sections or phases.
- **Not here:** what one report says (`../doctor/`, `../init.rb`).
