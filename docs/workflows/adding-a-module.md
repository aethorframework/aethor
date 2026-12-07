# Adding a module

A module is a piece of shared infrastructure that a profile can select for a capability (`database`,
`cache`, `messaging`, `storage`, `mail`, `discovery`, `ingress`, `tls`, `metrics`, `dashboards`,
`tracing`). Two files describe it; the pipeline does the rest.

1. **Pick the capability.** The vocabulary is in
   `lib/aethor/pipeline/capability_registry.rb` (`Capabilities`). A module that provides a
   token no one lists is rejected by the manifest validator. A new capability is a larger change: it
   also needs wiring in `networking/` or `observability/` and a profile key in
   `lib/aethor/pipeline/pack/`.
2. **The manifest.** Create `modules/<name>/module.yml`, modelled on `modules/redis/module.yml`
   (no dependencies) or `modules/traefik/module.yml` (depends on a capability):

   ```yaml
   apiVersion: aethorframework.org/v1alpha1
   kind: Module
   metadata:
     name: <name>
     version: "<default image tag>"
     description: <one sentence, what the module gives the stack>
   capabilities:
     provides:
       - <capability>
   dependencies:
     capabilities: []        # capabilities that must be active; `modules: []` to name modules
   assets:
     compose: compose/<name>.compose.yml
   health:
     type: compose           # or http
     test: <command, or the path for http>
   ```

3. **The Compose fragment.** Create `compose/<name>.compose.yml`. Pin the image to a tag, add a
   healthcheck that matches `health:`, and give every service a name that cannot collide with a
   workspace service. Follow the conventions (volumes, networks, labels) of the closest fragment in
   `compose/`.
4. **Register it.** Add the name to `CapabilityRegistry::Modules` (`CAPABILITY_MODULES` or
   `OBSERVABILITY_MODULES`, and `MODULES`). The doctor and the lock read the same list.
5. **Use it in the sample pack.** If it should be selectable out of the box, add it to a profile in
   `examples/workspace-pack/local.yml`. That file is also the default of every pack that has
   not ejected its own, so the change reaches them on the next `aethor init`.
6. **Specs.** `spec/package/aethor_asset_resolution_spec.rb` checks that the modules and Compose files
   ship. Add a spec that resolves a profile using the module and renders its fragment, next to
   `spec/aethor/pipeline/rendering/engine_spec.rb`.
7. **Try it** in `bin/sandbox` ([trying the gem](trying-the-packaged-gem.md)): `aethor plan`, then
   `aethor up`, then `aethor doctor`.
8. **Manifest and docs.** Run `script/generate_manifest`. Add the module to the README's list of
   shipped infrastructure and a line under `## [Unreleased]` in `CHANGELOG.md`.

Keep the module's own knowledge in its manifest and fragment. If the stack needs code that only makes
sense for this tool (labels, config files), put it in an adapter ([adding an
adapter](adding-an-adapter.md)), not in `networking/` or `rendering/`.
