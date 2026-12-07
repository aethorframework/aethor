# TLS adapters

One adapter per tool that signs the certificate of the platform domain; `mkcert.rb` is the default.
The `implementation` of the TLS secret names it (`tls_id`). It runs on the host: it checks its command,
trusts its CA in the OS store and writes the certificate files.

- **Goes here:** the adapter and its own helpers (`mkcert/ca_trust.rb`).
- **Not here:** when certificates are written or reused (`pipeline/networking/tls_provisioner.rb`).
