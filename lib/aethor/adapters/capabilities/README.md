# Capability adapters

One directory per capability, one adapter per tool that serves it. Each adapter stands for one
module of `modules/` and inherits from `Service` (`service.rb`), whose class methods are the contract:

- `module_name`: the catalog module, which is also its Compose service;
- `display_name`: how people write the name of the tool;
- `port`: the port it listens on inside the stack, or nil;
- `routed?`: whether the ingress gives it a host of its own;
- `credentials`: the environment keys of its admin user (`:user`, `:password`), or nil;
- `healthcheck_test(user)`: a Compose healthcheck that needs that user, or nil.

On top of that each capability adds what only its tool knows: the URL of the database (`database/`),
the scrape and datasource documents (`metrics/`, `dashboards/`), the collector config (`tracing/`),
the certificate authority (`tls/`), the catalog of services (`discovery/`), the routing labels
(`ingress/`, see its README).
