# Releasing (maintainers)

A release is a signed, annotated `vX.Y.Z` tag on `main`. The **Release** workflow publishes it to
RubyGems.org with trusted publishing (OIDC), so no API key is stored. The one-time setup of the
publisher and of the `release` environment is in [`CONTRIBUTING.md`](../../CONTRIBUTING.md#one-time-setup).

1. **Version.** Set `Aethor::VERSION` in `lib/aethor/version.rb`.
2. **Notes.** Move the entries under `## [Unreleased]` in `CHANGELOG.md` to a new section with the
   version and today's date.
3. **Manifest.** `script/generate_manifest`, then `script/generate_manifest --check`. The workflow runs
   the check and refuses an out-of-date `MANIFEST`.
4. **Checks.** `bundle exec rspec`, `bundle exec rubocop`, `bundle exec reek .` and
   `script/installed_gem_acceptance`, all green.
5. **Commit and push `main`.** The version, the changelog and the manifest go in one signed commit.
6. **Tag and push the tag.**

   ```bash
   git tag -s v0.1.0 -m "aethor 0.1.0"
   git push origin v0.1.0
   ```

7. **The workflow** checks that the tag's commit is on `main` and that the tag matches
   `Aethor::VERSION`, then runs the manifest check, RSpec, RuboCop and Reek, builds the gem, pushes it
   and creates the GitHub Release.

A published version cannot be reused, only yanked. A tag that is not `vX.Y.Z` runs nothing.

Choosing the version: while the gem is 0.x, a change to a command name, a flag, a pack file format or
the extension API is a minor and is called out in the changelog.
