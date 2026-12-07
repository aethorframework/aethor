# Platform stack

The facade over the stack the other layers call (`PlatformStack`): which runtime backs it, its
lifecycle, read-only inspection, the image identity of a running service and the stacks the workspace
left under a former `metadata.name` (`RenamedStacks`).

- **Goes here:** operations on the stack as a whole.
- **Not here:** Compose argv (`../compose_commands.rb`).
