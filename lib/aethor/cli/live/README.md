# Live views

A command that follows what it shows until Ctrl+C (`aethor status` in a terminal).

- **Goes here:** the loop that renders a frame every few seconds (`view.rb`), drawing it in place (`screen.rb`), and
  the shell a frame is printed into (`captured_shell.rb`).
- **Not here:** what a frame shows (`interactors/`, `presenters/`), or which command is live (`commands/`).
