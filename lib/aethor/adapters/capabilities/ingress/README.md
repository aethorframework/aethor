# Ingress

Turns the routes of aethor into the configuration of one ingress implementation. The value of
`network.ingress` selects the adapter by its id (`Pipeline::Networking::IngressAdapters`).

Contract (class methods): `ingress_id` (String, the `network.ingress` value it serves),
`route_labels(name:, host:, port:)` (Hash of Compose labels that route HTTPS requests for `host` to
`port` of the labelled service) and `dashboard_labels(host:)` (the labels that serve the ingress
dashboard at `host`; empty when it has none).

An extension adds one with `extension.adapters(:ingress, klass)`.
