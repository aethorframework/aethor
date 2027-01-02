# Workspace lock

The parts of `WorkspaceLock` (`../workspace_lock.rb`): what a verb that writes a workspace takes so two processes of aethor do not write one thing at once.

- `claim.rb`: one lock a verb needs, a level (definition, render, node, checkout), a service and a mode (shared or exclusive), and the order they are taken in.
- `held_locks.rb`: the locks this process holds, so a verb that runs another does not take a lock twice.
- `acquisition.rb`: takes a set of locks without waiting and lets them go, all of them when one is refused.
- `records.rb`, `holder.rb`: who holds each lock, for the message of a verb that is refused.

- **Goes here:** how a lock is taken, held and recorded.
- **Not here:** what each verb needs (`../workspace_claims.rb`), and the steps that take them (`interactors/concerns/holds_workspace_lock.rb`).
