# Metrics adapters

One adapter per tool that serves the `metrics` facet of observability; `prometheus.rb` is the default.
It knows the format of its scrape configuration and how a dashboards tool reads it as a datasource.

- **Goes here:** the scrape document, scrape jobs, config file names and mount paths.
- **Not here:** which services are scraped (`pipeline/observability/target_discovery.rb`).
