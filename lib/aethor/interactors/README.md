# Interactors

Layer 2: what each command does. `commands/` has one organizer per verb, at the same path as its Thor
class; `steps/` holds the steps they run, by topic; `concerns/` what several share. `base.rb` injects
the shell, prompt, spinner and options, and gives `halt` (stop with exit 0) and `fail_reported`.

- **Goes here:** the sequence of a verb and the messages of each step.
- **Not here:** argument parsing (`cli/`) or domain logic (`pipeline/`, `workspace/`, `host/`).
