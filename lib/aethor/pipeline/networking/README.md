# Networking

Validates routing and TLS on the graph, provisions the certificates with the TLS adapter, fits the
ingress service to the machine, labels the routes with the ingress adapter, and routes the capabilities an
extension names by TCP inside the ingress (`ingress_tcp.rb`).

- **Goes here:** the networking stage.
- **Not here:** ingress or TLS tool knowledge (`adapters/capabilities/ingress/`, `adapters/capabilities/tls/`).
