# Extensions

The extension API: a gem declares `spec.metadata["aethor_extension"]`, aethor finds and loads it
(`discovery.rb`, `loader.rb`), and its `Aethor::Extensions.register` block adds commands, doctor
checks, locales, configuration kinds, adapters, policies, pack files and static sites (`extension.rb`).
The registry is sealed after loading.

What an extension can read, and add:

| Point | What it is | Where |
|---|---|---|
| `Aethor::Extensions::Services.for(product_root)` | The services of a workspace: name, display name, description, checkout path, whether it is cloned, whether its `aethor.yml` is valid, and its API versions with the OpenAPI document of each (`Service`, `Service::ApiVersion`). Read-only; it does not change the current product root | `services.rb`, `service.rb` |
| `extension.static_sites(provider)` | A directory of static files aethor serves in the stack at `<subdomain>.<network domain>`. The provider answers `entries(product_root:)` with `StaticSite` values. A site whose directory does not exist is left out | `static_site.rb`, rendered by `pipeline/rendering/workspace_apps/static_sites.rb` |
| `extension.pack_files(*names)` | YAML files of `.aethor/` that the extension reads and validates itself, so `aethor doctor` does not report them as unsupported. Aethor never reads them | `pack_files.rb` |

- **Goes here:** the registration surface. A change here is a change of the public API.
- **Not here:** the code that uses what extensions add (each layer reads `Aethor::Extensions`).
  `contributions.rb` and `aggregates.rb` only hold the lists an extension fills and the registry reads back.
