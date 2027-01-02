# Workspace claims

What `WorkspaceClaims` (`../workspace_claims.rb`) reads to say which locks a verb needs.

- `services.rb`: the services of the workspace: its nodes (the services of the last render, each with what it depends on) and the services `workspace.yml` declares.

- **Goes here:** reading the workspace's services for the locks of a verb.
- **Not here:** the locks themselves (`../workspace_lock/`).
