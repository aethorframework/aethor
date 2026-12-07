# Bootstrap steps

The steps of `aethor init` that depend on the first run: one consent for the host changes (`consent.rb`),
whether the projects still need init and skills (`gate.rb`), and the marker written once the stack
started (`persist.rb`). Later runs skip what the marker says is done.

- **Goes here:** the steps of the first bring-up.
- **Not here:** which phase runs them (`../../init/`).
