# Hook managers

Install the git hooks of an application. The init step `workspace/apps/init_steps/hooks.rb` picks the
adapter from the hook file the application has.

Contract (class methods): `command` (String), `available?` and `install(chdir:)`.
