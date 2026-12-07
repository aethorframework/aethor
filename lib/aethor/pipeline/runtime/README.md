# Runtime

Drives Compose on the container runtime: discover the rendered artifact, dispatch requests to the
runtime adapter, check images and report the start. `platform_stack/` is the facade the other layers
use.

- **Goes here:** the runtime stage and the adapter base class (`adapter.rb`).
- **Not here:** one runtime's commands (`adapters/runtime/`).
