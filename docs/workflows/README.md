# Workflows

Step-by-step procedures for the tasks that come back, for people and for agents. Each is one document.
Read [`../architecture.md`](../architecture.md) to know where things are and
[`../agents/standards.md`](../agents/standards.md) before writing code.

| I want to... | Read |
|---|---|
| Add or change an `aethor` command | [adding-a-command.md](adding-a-command.md) |
| Ship a new piece of infrastructure (a database, a broker, a tool) | [adding-a-module.md](adding-a-module.md) |
| Support another tool for something interchangeable (ingress, package manager, runtime) | [adding-an-adapter.md](adding-an-adapter.md) |
| Add a check to `aethor doctor` | [adding-a-doctor-check.md](adding-a-doctor-check.md) |
| Move or rename files under `lib/aethor` without breaking requires, locales and specs | [moving-files.md](moving-files.md) |
| Try my change the way a user gets the gem | [trying-the-packaged-gem.md](trying-the-packaged-gem.md) |
| Publish a version | [releasing.md](releasing.md) |

Every change ends with the same checks, at zero failures and offenses:

```bash
bundle exec rspec
bundle exec rubocop
bundle exec reek .                # with a path: without one it checks nothing
script/generate_manifest --check  # fails when a packaged file was added or removed
```

To add a workflow, create `docs/workflows/<verb-the-task>.md`, with numbered steps and links to the
documents it depends on, and add its row here.
