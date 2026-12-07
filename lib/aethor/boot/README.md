# Boot

What runs before any command: load the installed extensions, configure the locales (package plus
extension globs), then start the CLI. `entry.rb` is the entry point `bin/aethor` calls.

- **Goes here:** start-up order and the handling of errors that happen before a command runs.
- **Not here:** command dispatch (`cli/`) or the extension API itself (`extensions/`).
