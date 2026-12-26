# Docker helpers

Code that only the Docker runtime adapter (`../docker.rb`) uses: its engine and Compose plugin probes,
installing and starting the engine (`DockerEngine`, its `engine` hook) and the `docker` group guidance for a
socket the user may not open (`SocketGuidance`), the socket of the active context (`ContextSocket`), pruning
build history, listing the Compose projects a Compose file started (`ComposeProjects`, from the labels of its
containers), and `tools.yml`, the host tools it needs (read by `Host::AdapterTools`).

- **Goes here:** Docker CLI calls and Docker-only behaviour.
- **Not here:** what every runtime does (`pipeline/runtime/adapter.rb`).
