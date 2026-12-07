# Tracing adapters

One adapter per tool that collects traces; `otel.rb` (the OpenTelemetry collector) is the default. It
names the backend it forwards to, writes its collector configuration and the environment that makes a
service export traces.

- **Goes here:** the collector's config, ports and exporter environment.
- **Not here:** the backend that stores traces (`../tracing_backend/`).
