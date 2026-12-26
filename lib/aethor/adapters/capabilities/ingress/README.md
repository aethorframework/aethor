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
- `tcp_route(ingress, target, route)` routes every TCP connection on `route.port` of the ingress to the Compose
  service `target` on that port: an entrypoint named `route.name`, never published on the host
  (`Pipeline::Networking::IngressTcp`, for `extension.ingress_tcp`).
- `certificate_config` is the dynamic configuration that serves the workspace's certificate.
- `edge_service(mounts)` and `edge_config(routes)` run the adapter as the edge: one entry on the host's ports 80 and
  443, outside every workspace, in front of each workspace's ingress (`edge.rb`). `edge_service` takes
  `Edge::Mounts` (the host directory laid out like a workspace's `certs/`, Compose `extra_hosts`, and a host port
  per protocol it routes by name) and returns the edge's Compose service. `edge_config` takes `Edge::Routes` and
  returns the dynamic configuration: each domain and its subdomains passed through by SNI to an address, TLS
  untouched, and the hosts whose TLS the edge terminates itself, offering only `http/1.1`, sent to one address ahead
  of any passthrough. `Edge::Routes#by_name` maps each protocol, named by the module that speaks it (`postgres`), to
  host names and their addresses: on that protocol's listener the edge terminates TLS by host name and passes the
  plain protocol on. The adapter knows how each protocol it supports asks for TLS and what it negotiates, lists them
  in `edge_protocols`, and raises `ArgumentError` for any other. Traefik implements them in `traefik_edge.rb`, and
  routes `postgres` by name (STARTTLS, ALPN `postgresql`).

An extension adds one with `extension.adapters(:ingress, klass)`.
