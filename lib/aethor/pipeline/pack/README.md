# Pack

The workspace pack in `.aethor/`: its paths, the workstation and configuration documents, the profiles
(the variants in `profiles/` among them) and the active one, and the resolution of a profile into
capability bindings. `migration.rb` (with `migration/`) is what `aethor migrate` does with the
`local.yml` of an earlier release and the names a service's checkout still uses. `workspace/` is the
`workspace.yml` document.

- **Goes here:** loading, validating and resolving the pack.
- **Not here:** seeding the pack (`interactors/steps/workspace/seed.rb`).
