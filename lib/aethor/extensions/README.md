# Extensions

The extension API: a gem declares `spec.metadata["aethor_extension"]`, aethor finds and loads it
(`discovery.rb`, `loader.rb`), and its `Aethor::Extensions.register` block adds commands, doctor
checks, locales, configuration kinds, adapters, policies, pack files and static sites (`extension.rb`).
The registry is sealed after loading.

What an extension can read, and add:

| Point | What it is | Where |
|---|---|---|
| `Aethor::Extensions::Services.for(product_root)` | The services of a workspace: name, display name, description, checkout path, whether it is cloned, whether its `aethor.yml` is valid, and its API versions with the OpenAPI document of each (`Service`, `Service::ApiVersion`). Read-only; it does not change the current product root | `services.rb`, `service.rb` |
| `extension.static_sites(provider)` | A directory of static files aethor serves in the stack at `<subdomain>.<network domain>`. The provider answers `entries(product_root:)` with `StaticSite` values. A site is **off** (`enabled: false`: offered, not turned on), **not built** (on, its directory missing) or **served**; only a served site gets a service, and the extension's `hints` (`off:`, `not_built:`) say the step that moves the others on: the commands that show the portal print it (`off: <hint>`), and the portal's chip says `off: run aethor doctor`, with the hint in its tooltip, so the extension's doctor check should say the same step. A site the extension does not return is shown nowhere: that is how a person turns it off for good | `static_site.rb`, rendered by `pipeline/rendering/workspace_apps/static_sites.rb` |
| `extension.pack_files(*names)` | YAML files of `.aethor/` that the extension reads and validates itself, so `aethor doctor` does not report them as unsupported. Aethor never reads them | `pack_files.rb` |
| `extension.workspace_section(name, contract)` | A top-level section of `.aethor/workspace.yml` the extension owns (a key matching `[a-z][a-z_]*`, not `apiVersion`, `kind`, `metadata` or `services`). Aethor validates the rest of the file and hands the section to `contract.errors(value)`, which answers its problems without the section name; aethor reports each as `<name>.<message>`. Without the extension, the section is reported as not a section of `workspace.yml`. Aethor never reads what the section says | `workspace_section.rb`, checked by `pipeline/pack/workspace/contract.rb` |

- **Goes here:** the registration surface. A change here is a change of the public API.
- **Not here:** the code that uses what extensions add (each layer reads `Aethor::Extensions`).
  `contributions.rb` and `aggregates.rb` only hold the lists an extension fills and the registry reads back.
