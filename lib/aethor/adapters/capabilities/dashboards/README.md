# Dashboards adapters

One adapter per tool that serves the `dashboards` facet of observability; `grafana.rb` is the default.
It also writes the provisioning document that points the tool at the metrics backend.

- **Goes here:** the tool's module name, port, credentials, provisioning paths and documents.
- **Not here:** when and where the stage writes them (`pipeline/observability/`).
