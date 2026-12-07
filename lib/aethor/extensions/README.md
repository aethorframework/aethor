# Extensions

The extension API: a gem declares `spec.metadata["aethor_extension"]`, aethor finds and loads it
(`discovery.rb`, `loader.rb`), and its `Aethor::Extensions.register` block adds commands, doctor
checks, locales, configuration kinds, adapters and policies (`extension.rb`). The registry is sealed
after loading.

- **Goes here:** the registration surface. A change here is a change of the public API.
- **Not here:** the code that uses what extensions add (each layer reads `Aethor::Extensions`).
