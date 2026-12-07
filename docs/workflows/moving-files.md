# Moving files

Moving a file under `lib/aethor` touches more than the file: the `require_relative` lines that point at
it, its mirrored spec, its locale file and the I18n scope inside it. `dev/move.rb` does those together.
It is a maintainer tool: it is not packaged, and it has its own spec (`spec/dev/move_spec.rb`).

1. **Start from a clean index.** The tool refuses to run when something is staged, so the renames are the
   only staged change and the diff is easy to read. Commit or unstage first.
2. **Plan.** `ruby dev/move.rb --dry-run FROM TO`, with both paths under `lib/aethor`. It lists every
   file that would move: the lib files, their specs under `spec/aethor/` and their locale files under
   `config/locales/`.
3. **Move.** Run it without `--dry-run`. It uses `git mv`, so history follows. Add `--const OLD=NEW` for
   each constant that changes name (a whole word, alone or inside a longer path such as
   `::Aethor::Pack::Loader`). It also renames the dotted scope of the moved path (`pack.loader` to
   `pipeline.pack.loader`) and re-nests the keys of the moved locale files.
4. **Read the warnings.** The tool rewrites the `module`/`class` nesting of a moved file so it spells
   the new path, keeping `class` where the old chain had one. It leaves a file alone when its constant
   does not spell its path (an `errors.rb`) or when code sits between two levels of the chain (a
   `Data.define` the file reopens as a class), and it cannot fix these, so it lists them:
   - a file whose nesting no longer spells its path (`module Pack` inside `pipeline/pack/loader.rb`):
     edit the `module` lines by hand;
   - a relative reference to a constant that moved to another namespace (`Validation::YamlLoader`
     written inside the pipeline after `Validation` went to `support/`). Ruby resolves it only when the
     line runs, so `load_every_file` does not catch it: fix every one the tool lists;
   - a path built from `__dir__` or `__FILE__`, whose number of `..` may be wrong now;
   - a locale file whose keys it could not re-nest;
   - a `require_relative "."` left in `lib/`.
5. **Check.** Run the guards, then the usual three:

   ```bash
   bundle exec ruby -Ilib -Ivendor dev/load_every_file.rb   # every lib file loads on its own
   bundle exec rspec spec/package/characterisation_spec.rb  # help, render, doctor and extension API unchanged
   bundle exec rspec && bundle exec rubocop && bundle exec reek .
   ```

   The suite loads the whole gem first, so it can pass while a file fails alone.
   `dev/load_every_file.rb` is the check for that. After a bulk move, also run a real command from
   `bin/sandbox` ([trying the gem](trying-the-packaged-gem.md)).
6. **Manifest and READMEs.** `script/generate_manifest` when a packaged file moved. A moved directory
   takes its `README.md` with it: update what it says, and the README of the old and the new parent.
   A new directory needs a README (`spec/package/layout_directories_spec.rb`). A moved file listed in
   `dev/mirror_allowlist.yml` or `dev/dead_code/keep.yml` needs its new path there.

A large move (a whole namespace) is worth a rehearsal on a worktree copy first
(`git worktree add --detach <scratch> HEAD`): run the moves and the gate there, keep the fixes as a
script, then run the script on the real tree.

The tool appends each move, with the constants the file declared, to `tmp/constant-moves.yml`
(outside version control), so a gem that extends aethor can follow the renames.

A characterisation fixture that fails after a move means a user-visible change. Fix the code. Only when
the change is intended, regenerate with `UPDATE_CHARACTERISATION=1 bundle exec rspec
spec/package/characterisation_spec.rb` and review the fixture diff.
