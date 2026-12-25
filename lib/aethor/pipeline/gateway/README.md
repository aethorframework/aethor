# Gateway

The routes of a workspace's API gateway (`table.rb`): each path template of each service's OpenAPI documents, its
methods, its API version, and the service and port that answer it, read from the checkouts. Two services declaring
the same path template and method stop the render with both named, so every path has one owner. The gateway's
adapter (`adapters/capabilities/gateway/`) turns the table into its own configuration.

- **Goes here:** which service owns which path.
- **Not here:** the gateway's configuration format (its adapter) and the host routing (`networking/`).
