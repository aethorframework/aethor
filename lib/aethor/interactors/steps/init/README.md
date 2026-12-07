# Init phases

The phases of `aethor init`, in order: `workspace.rb` (the pack and the profile), `machine.rb` (package
manager, host tools, `aethor.lock`), `services.rb` (clones and the container contract), `containers.rb`
(consent for the host changes, then the stack) and `projects.rb` (project init and skills, first run
only). Each is a flow of steps that `phase.rb` runs under `Presenters::Init`, so it prints one line.
`close.rb` prints the apps portal and the next steps.

- **Goes here:** which steps make a phase and what its line says.
- **Not here:** the steps themselves (`../workspace/`, `../workstation/`, `../repositories/`, `../stack/`)
  or how the lines read (`presenters/init.rb`).
