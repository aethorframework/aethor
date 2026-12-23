# Service manifest

Reads `aethor.yml` at the root of a service: what the service is and what it needs, as the schema
`service-v1.json` defines it (a copy of `service/v1.json` of `aethorframework/schema`, so it works
offline). `document.rb` validates a file; `settings.rb` turns it into the values the stack renders from and how the service names itself,
with a default for every field. `api_versions.rb` says which API versions a service has and where each OpenAPI document is
in its checkout; `api_check.rb` compares that with the manifest.

- **Goes here:** reading and validating the service's own description.
- **Not here:** what the stack does with the values (`pipeline/rendering/workspace_apps/`), or the init
  overrides of `.aethor/init.yml` (`../manifest.rb`).
