# Ingress

Turns the routes of aethor into the configuration of one ingress implementation. The value of
`network.ingress` selects the adapter by its id (`Pipeline::Networking::IngressAdapters`).

Contract (class methods): `ingress_id` (String, the `network.ingress` value it serves),
`route_labels(name:, host:, port:)` (Hash of Compose labels that route HTTPS requests for `host` to
`port` of the labelled service) and `dashboard_labels(host:)` (the labels that serve the ingress
dashboard at `host`; empty when it has none).

Optional hooks, asked only when the adapter answers them (`Adapters::Hooks`):

- `join_network(service, network)` and `use_docker_socket(service, socket)` fit the ingress's Compose service to the
  workspace's network and the active Docker context.
- `certificate_config` is the dynamic configuration that serves the workspace's certificate.
- `edge_service(mounts)` and `edge_config(routes)` run the adapter as the edge: one entry on the host's ports 80 and
  443, outside every workspace, in front of each workspace's ingress (`edge.rb`). `edge_service` takes
  `Edge::Mounts` (the host directory laid out like a workspace's `certs/`, and Compose `extra_hosts`) and returns
  the edge's Compose service. `edge_config` takes `Edge::Routes` and returns the dynamic configuration: each
  domain and its subdomains passed through by SNI to an address, TLS untouched, and the hosts whose TLS the edge
  terminates itself, offering only `http/1.1`, sent to one address ahead of any passthrough. Traefik implements
  them in `traefik_edge.rb`.

An extension adds one with `extension.adapters(:ingress, klass)`.
