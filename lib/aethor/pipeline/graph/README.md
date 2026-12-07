# Graph

Builds the graph of the resolved platform: modules, services, networks and secrets as nodes, and their
relations (routes, secures, scrapes, exports...) as edges, from node and edge contributors.

- **Goes here:** the graph model, its builder and its invariants.
- **Not here:** what a stage does with the graph (each stage reads it).
