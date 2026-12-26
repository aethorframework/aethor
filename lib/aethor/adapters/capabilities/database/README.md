# Database adapters

One adapter per tool that serves the `database` capability; `postgres.rb` is the default. Besides the
`Service` contract it builds the URL an app connects with, and names the host port and the database
that always exists. `contract_engine` (optional) is the engine a workspace's contract and a service's
`aethor.yml` name, when it is not the module's name (`postgresql` for `postgres`).

- **Goes here:** everything that differs between database engines.
- **Not here:** the Compose service of the workspace apps (`pipeline/rendering/workspace_apps/`).
