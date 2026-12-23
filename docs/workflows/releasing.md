# Releasing (maintainers)

Merging a version bump is the release: there is no manual tag or local command. The one-time setup of
the publisher is in [`CONTRIBUTING.md`](../../CONTRIBUTING.md#releasing-maintainers).

`main` is protected: it requires a pull request, passing checks and signed commits, so nothing is
committed or pushed to it directly.

1. **Notes.** Add them under `## [Unreleased]` in `CHANGELOG.md`.
2. **Bump.** On a branch, run `bin/bump patch` (or `minor`, `major`, or an exact `X.Y.Z`). It rewrites
   `lib/aethor/version.rb`, folds `## [Unreleased]` into a dated section, and updates the pins in
   `README.md` and `Gemfile.lock`. Specs that name the version read `Aethor::VERSION`.
3. **Manifest.** `script/generate_manifest` when files were added or removed; the workflow runs
   `script/generate_manifest --check` and refuses an out-of-date `MANIFEST`. Commit the files.
4. **Pull request.** Open it, wait for the checks and the CLA job, and merge it.
5. **Publish.** The workflow sees the untagged version, checks the `MANIFEST`, runs RSpec (with the
   installed-gem acceptance), RuboCop and Reek, then `rake release`: it builds the gem, tags `vX.Y.Z`,
   pushes the tag and the gem, and creates the GitHub Release with the `.gem` attached.

A published version cannot be reused, only yanked. A push to `main` that keeps the version publishes
nothing.

If the workflow fails after the merge, fix the cause and run **Release** again from the Actions tab
(`workflow_dispatch`) on `main`: it releases as long as the tag is still missing. A dispatch on another
branch does nothing.

Choosing the version: while the gem is 0.x, a change to a command name, a flag, a pack file format or
the extension API is a minor and is called out in the changelog.
