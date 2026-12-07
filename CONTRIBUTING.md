# Contributing to aethor

Thanks for your interest in contributing. This document explains how to propose changes and the agreement every contribution needs.

By participating you agree to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

- Open an issue to discuss non-trivial changes before writing code.
- Keep pull requests focused: one change, with tests and a note under `## [Unreleased]` in `CHANGELOG.md`.

## Development setup

```bash
bundle install
bundle exec rspec
bundle exec rubocop
bundle exec reek .
```

The Ruby version is pinned in `.ruby-version`. Pull requests must pass RSpec, RuboCop and Reek. The RuboCop and Reek configuration is the strict default: fix the code or the spec instead of disabling a cop or silencing a smell, and keep one expectation per example.

Specs live under `spec/aethor/` and mirror the path of the file they cover in `lib/aethor/`. Run `script/installed_gem_acceptance` to build the gem and check it installs and runs from a temporary directory.

The gem ships an explicit file list in `MANIFEST`. After you add or remove a packaged file, run `script/generate_manifest` and commit the result. `script/generate_manifest --check` verifies it.

## Trying a change by hand

`bin/sandbox` builds the gem from your checkout and installs it in a sandbox apart from the gems of your machine, so you can run `aethor` the way a user gets it:

```bash
bin/sandbox build                  # build the gem and install it in the sandbox
bin/sandbox shell                  # a shell in the sandbox workspace, with the sandbox `aethor` first in PATH
aethor init                        # creates .aethor/ and stops
# edit .aethor/workspace.yml
aethor init                        # tools, clones, stack
aethor doctor
exit                               # back to the checkout
bin/sandbox reset                  # `aethor implode --force`, then remove the workspace and its state
bin/sandbox clean                  # reset, then remove the whole sandbox, installed gems included
```

After a code change, run `bin/sandbox build` again; a shell you already opened picks up the new install. `bin/sandbox build --reset` removes the installed gems first, dependencies included, for a clean install. `bin/sandbox pwd` prints the workspace directory, to open its files in your editor, and `eval "$(bin/sandbox env)"` puts the sandbox install first in the current shell (`GEM_HOME`, `GEM_PATH`, `PATH`, the XDG directories). `rake sandbox` and `rake "sandbox[--reset]"` do the same as `bin/sandbox build` and `bin/sandbox build --reset`. `bin/sandbox -h` lists the commands.

- **Where it lives:** `${XDG_CACHE_HOME:-~/.cache}/aethor/sandbox`, outside the checkout. Set `AETHOR_SANDBOX` to move it. The workspace is its `workspace/` directory.
- **What is isolated:** the installed gems and aethor's per-user state, data and cache (`XDG_*_HOME` point inside the sandbox). Its product root binding, skills and preferences never touch those of an aethor you installed yourself, and `bin/sandbox reset` only removes the sandbox's.
- **What is shared:** Docker, the host tools, mise's runtimes (`MISE_DATA_DIR` and `MISE_STATE_DIR` keep your own) and mkcert's local CA (`CAROOT` keeps yours). `aethor implode` also prunes the Docker build cache of the machine. The sample pack's Compose project is named after the workspace (`sample`), so stop a real workspace with the same name before starting the sandbox one.
- **Local gems:** a gem the `Gemfile` takes with `path:` (`gem "aethor-cli-kit", path: "../cli-kit"`) is built from that checkout and installed in the sandbox first, so `bin/sandbox build` works while that gem is not published. Check the sibling checkout out beside this one.
- **What ships:** only the files `MANIFEST` lists. `bin/sandbox` warns when it is out of date; run `script/generate_manifest` after adding a file.

## Licensing of contributions

This project is licensed under the [Apache License 2.0](LICENSE.txt), and Aethor Framework also develops separate commercial editions that build on it. To make that possible, every contributor agrees to the [Contributor License Agreement](CLA.md) (CLA) before a contribution is merged.

In short, the CLA means that:

- Your contribution becomes part of the project, and Aethor Framework may use, modify, sublicense and distribute it under any license terms, including commercial ones.
- You confirm that the work is yours, or that you have the right to submit it.
- You keep the right to use your own work for any purpose.
- You get credit in the commit history.

Read [CLA.md](CLA.md) for the exact terms. To accept it, comment this on your first pull request:

```
I have read the CLA and I agree to it
```

Contributions on behalf of a company need a corporate agreement: write to <dev@aethorframework.org> first.

## Trademarks

The Aethor names and logo are not covered by the code license. See [TRADEMARKS.md](TRADEMARKS.md) before naming a fork, package or product.

## Releasing (maintainers)

Releases are published to [RubyGems.org](https://rubygems.org/gems/aethor) by the **Release** workflow when a signed, annotated `vX.Y.Z` tag whose commit is on `main` is pushed. The tag must match `Aethor::VERSION` in `lib/aethor/version.rb`. Publishing uses RubyGems.org [trusted publishing](https://guides.rubygems.org/trusted-publishing/) (OIDC), so no API key is stored in the repository. A published version cannot be reused, only yanked.

### One-time setup

- **GitHub environment.** The repository has an environment named `release` (Settings → Environments). The workflow runs on the pushed tag, so its deployment rule allows tags matching `v*` (or no rule); one that allows only the `main` branch refuses the run.
- **RubyGems.org trusted publisher.** It names the owner `aethorframework`, the repository `aethor`, the workflow `release.yml` and the environment `release`. Before the first release the gem does not exist yet, so it is a *pending* trusted publisher for the gem name `aethor` (rubygems.org → Profile → Trusted publishers); the first push turns it into the publisher of the gem. Renaming the workflow or the environment breaks publishing until the publisher is updated.
- **`RUBYGEMS_OWNER_ID`.** A repository variable (Settings → Secrets and variables → Actions → Variables) with the numeric id of the RubyGems.org account that will own the gem (`https://rubygems.org/api/v1/gems/aethorify/owners.json` shows the id of the account that owns the other gems). A pending trusted publisher needs it to push a new gem; once the gem exists it is not used and can be removed.

### Cutting a release

1. Run `bin/bump X.Y.Z` (or `patch`, `minor`, `major`). It sets `Aethor::VERSION`, moves the notes from `## [Unreleased]` to the new version in `CHANGELOG.md` with today's date, refreshes the pins in `README.md` and the version in `Gemfile.lock`, and lists the files to commit. Commit them and push `main`.
2. Tag and push:

   ```bash
   git tag -s v0.1.0 -m "aethor 0.1.0"
   git push origin v0.1.0
   ```

The workflow checks the tag, the `MANIFEST`, RSpec, RuboCop and Reek, then builds and pushes the gem and creates the GitHub Release.

`bin/bump` only moves to a higher version. The first release, `0.1.0`, which `lib/aethor/version.rb` already holds, gets its date in `CHANGELOG.md` by hand before the tag.

## Reporting security issues

Do not open a public issue for a vulnerability. Write to <dev@aethorframework.org> with the details and we will respond privately.
