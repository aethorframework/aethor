# mkcert helpers

Code that only the mkcert adapter (`../mkcert.rb`) uses: the check of whether its CA is already in the
trust store of the OS, and `tools.yml`, the host tool it needs (read by `Host::AdapterTools`).

- **Goes here:** mkcert-specific probes.
- **Not here:** consent and messages about trusting the CA (`host/`, `presenters/guidance/`).
