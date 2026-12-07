# Mail adapters

One adapter per tool that serves the `mail` capability; `mailpit.rb` is the default. Its inbox sits
behind the ingress, so it is `routed?` and names its port.

- **Goes here:** the mail tool's module name, port and credentials.
- **Not here:** SMTP settings of the apps (their own configuration).
