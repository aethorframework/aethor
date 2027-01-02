# Runtime

Drives Compose on the container runtime: discover the rendered artifact, dispatch requests to the
runtime adapter, check images and report the start. `platform_stack/` is the facade the other layers
use.

What keeps two processes of aethor from writing one thing of a workspace at once is `workspace_lock.rb` (its parts are in
`workspace_lock/`), and `workspace_claims.rb` says which locks each verb takes.

The adapter base class answers the hooks every runtime may override (`host_hooks.rb`): its engine
(`EngineResult`), socket, build caches, Compose file names and image registry (`ImageRegistry`).
`PlatformStack.runtime_adapter` and `PlatformStack.engine` are those of the workspace's runtime, or of the default
one where there is no workspace to say.

- **Goes here:** the runtime stage and the adapter base class (`adapter.rb`).
- **Not here:** one runtime's commands (`adapters/runtime/`).
