# Gateway adapters

One adapter per tool that serves the `gateway` capability, the API gateway of a workspace; `traefik.rb` is the
default. A workspace has one only when a profile of `.aethor/local.yml` declares it (`gateway: { module:
traefik-gateway }`). The gateway answers at `api.<domain>` behind the ingress (`subdomain` is `api`) and sends each
path of the services' OpenAPI documents to the service that declares it (`pipeline/gateway/`); any other path is a
404. The kind is open to extensions (`gateway_id`).

Contract, besides the service's: `gateway_id`, `subdomain`, and `route_config(table)`, the gateway's own
configuration for a `Pipeline::Gateway::Table`, which the render writes beside the Compose file
(`gateway/routes.yml`, mounted into the service).

- **Goes here:** the gateway tool's module name, port and the shape of its routes.
- **Not here:** which paths a service owns (the table, from the documents) and the host routing of the ingress.
