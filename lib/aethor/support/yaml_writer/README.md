# YAML writer

The parts of `Support::YamlWriter`: a line of a document (`line.rb`), the lines a mapping spans (`span.rb`) and
one change at a key path (`placement.rb`).

- **Goes here:** editing block-style YAML line by line, keeping comments and layout.
- **Not here:** what a file means (the pack, a service's `aethor.yml`).
