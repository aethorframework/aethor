# Ingress

Turns the routes of aethor into the configuration of one ingress implementation. The value of
`network.ingress` selects the adapter by its id (`Pipeline::Networking::IngressAdapters`).

Contract (class methods): `ingress_id` (String, the `network.ingress` value it serves) and
`render(compose, plan)`, which turns what the ingress serves, in no adapter's terms
(`Pipeline::Networking::IngressPlan`), into its edits of the Compose document and returns the document. A plan
names the ingress's Compose service and any of: the workspace's namespace (its Compose project and network), the
runtime's socket, the HTTPS routes (a service, its host and its port), the host of the ingress's dashboard, and the
modules routed by TCP on their own port (`extension.ingress_tcp`; never published on the host). Each stage hands
the adapter the parts it knows (`IngressHost`, `IngressWiring`, `IngressTcp`). Traefik renders labels and its
command (`traefik_render.rb`); an ingress configured by a file would write that file and mount it.

Optional hooks, asked only when the adapter answers them (`Adapters::Hooks`):

- `certificate_config` is the dynamic configuration that serves the workspace's certificate, which the TLS
  provisioner writes with the certificate.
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
