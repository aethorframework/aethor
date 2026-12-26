# Migrating to 0.10

aethor 0.10 splits what `.aethor/local.yml` held between three places, and renames one key of a service's
`aethor.yml`. A pack and services of an earlier release keep working in 0.10, with a note in
`aethor doctor`; the next minor release no longer reads the old names.

## What goes where

| Before | In 0.10 |
|---|---|
| `local.yml` `runtime.implementation`, `host.runtime_manager` | `host.yml` `runtime`, `runtime_manager` |
| `local.yml` `network.ingress`, `network.dns`, `network.static_hosting` | `host.yml` `ingress` (with the version of the default profile's ingress), `dns`, `static_hosting` |
| `local.yml` the default profile's `tls` | `host.yml` `tls` |
| `local.yml` `network.domain`, `policy` | `workspace.yml` `network.domain`, `policy` |
| `local.yml` the default profile | `workspace.yml` `capabilities` (each with its `contract`: the engine and the major version) |
| `local.yml` every other profile | `.aethor/profiles/<name>.yml`, a variant of the default (`kind: Profile`) |
| `local.yml` `services.skip` | `.aethor/state/skip`, one name per line |
| `local.yml` `host.tools` | Gone: the adapters `host.yml` chooses declare their tools |
| a service's `aethor.yml` `spec.build.dockerfile` | `spec.build.file` |

`host.yml` is `$XDG_CONFIG_HOME/aethor/host.yml` (`~/.config/aethor/host.yml` by default): the machine's choices,
for every workspace on it. What it does not say comes from the defaults packaged with aethor.

## Steps

1. See the plan: `aethor migrate --dry-run`. It names each file it would change, and what it would leave out (the
   tools of `host.tools`, a key of a profile the contract has no place for).
2. Migrate: `aethor migrate`. It writes `host.yml` (only the choices it does not make yet), the sections
   `workspace.yml` lacks (line by line, so its comments stay), `profiles/*.yml` and `.aethor/state/skip`, then
   removes `local.yml`. In each service's `aethor.yml` it renames the key.
3. Check: `aethor doctor` shows no note for the pack nor the services, and `aethor plan` shows nothing to change.
4. Commit `.aethor/` in the workspace, and `aethor.yml` in each service.

A file the migration cannot change line by line (a flow mapping, an anchor) is refused with the key named; edit
that key by hand and run `aethor migrate` again.

The services that `aethorify` creates from its 0.10 release on already use the new key.

A service no longer needs `bin/docker-entrypoint.dev`: the development image starts what it names. Its image is
the file `spec.build.file` names, else the first of `Dockerfile.dev`, `Containerfile.dev`, `dev.dockerfile` and
`dev.containerfile` it has; `spec.build.target` builds one stage of a multi-stage image.
