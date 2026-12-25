# Static hosting adapters

One adapter per web server that serves the static sites extensions offer (`extension.static_sites`, rendered by
`pipeline/rendering/workspace_apps/static_sites.rb`); `nginx.rb` is the default. `network.static_hosting` of
`.aethor/local.yml` chooses another (`nginx` when it says nothing). Each served site gets its own service from the
adapter's image, its directory mounted read-only at the adapter's document root, behind the ingress at
`<subdomain>.<domain>`. The kind is open to extensions (`static_hosting_id`).

Contract: `static_hosting_id`, `image`, `document_root`, `port`.

- **Goes here:** how a web server serves a directory.
- **Not here:** which sites there are and their states (the extensions and `static_sites.rb`).
