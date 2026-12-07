# Adding a doctor check

`aethor doctor` runs one check per concern and groups their findings in four sections: the workspace,
this machine, the containers and the services. A section without problems is one line; under a section
with problems, each problem is a line. The report ends with the next steps, each once, and `aethor
doctor -v` prints every check instead.

1. **The class.** Create `lib/aethor/pipeline/doctor/checks/<name>.rb`, modelled on `checks/lock.rb`:
   a class with a `SCOPE`, a class method `id` (a symbol), a class method `section` (`:workspace`,
   `:machine`, `:containers` or `:services`; without it the check belongs to the workspace) and a class
   method `call` that returns a `Finding` built with `Base.ok`, `Base.warning` or `Base.error`
   (`id, message, resolution, **extras`). A check does not change anything.
   - `message` is one line: what the check found.
   - `resolution` is what the user does about it: a string, a `NextStep` (`action` and, optionally,
     `purpose`, such as `aethor init` and `clones pay`), a list of either, or `nil`. Two
     findings that ask for the same action share one step.
   - `details:` are the lines under the section when one line is not enough (one per service).
   - `repairs:` are what `aethor doctor --fix` can repair on this machine (`Repair::ORDER`); the report
     offers them as one `aethor doctor --fix`, so do not repeat that command in `resolution`.
   - `note:` is a few words a passing check adds to the line of its section (`profile default`).
   - Something that is not a problem yet (no render before the first `aethor up`) is `ok`.
2. **Register it.** `require_relative` it in `lib/aethor/pipeline/doctor/engine.rb` and add it to
   `LOCAL_CHECKS` with the checks of its section, in the position that matches the pipeline (a check
   that needs the resolved profile comes after `Profile` and `Resolution`). A raised error becomes an
   error finding, so a check can let a stage's own error propagate.
3. **Messages.** Add them under `config/locales/pipeline/doctor/checks/<name>/en.yml` with the check's
   `SCOPE` (`pipeline.doctor.checks.<name>`). Write what is wrong and what to run, in the words of the
   person at the terminal. A message that names a tool takes the name from its adapter
   (`I18n.t(..., tool: adapter.display_name)`); the vendor boundary spec fails on a tool name in a locale
   file outside `config/locales/adapters/`.
4. **Specs.** `spec/aethor/pipeline/doctor/` mirrors the checks. Cover ok, warning and error with
   temporary directories and the real stage; `spec/support/doctor_events.rb` has stand-in checks,
   findings and reports, and `spec/support/recording_shell.rb` records what the report prints.
5. **Run it** from the sandbox: `aethor doctor` and `aethor doctor -v`, in a workspace where the check
   passes and one where it does not.
6. **Manifest and docs.** `script/generate_manifest`, and a line under `## [Unreleased]`.

An extension adds its own checks with `extension.doctor_checks`, and they run after the built-in ones.
