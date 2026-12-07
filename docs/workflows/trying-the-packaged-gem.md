# Trying the packaged gem

Specs run the code from the checkout. A user runs the installed gem, which holds only the files
`MANIFEST` lists. `bin/sandbox` builds that gem from your checkout and installs it apart from the gems
of your machine, so you try a change the way a user gets it.

```bash
script/generate_manifest           # first, if you added or removed a packaged file
bin/sandbox build                  # build the gem and install it in the sandbox
bin/sandbox shell                  # a shell in the sandbox workspace, with the sandbox `aethor` first in PATH
aethor init git@github.com:acme/cart.git   # creates .aethor/, then tools, clones, stack
aethor doctor
aethor remove cart                 # out of workspace.yml; the clone stays unless --delete
exit
bin/sandbox reset                  # `aethor implode --force`, then remove the workspace and its state
bin/sandbox clean                  # reset, then remove the whole sandbox, installed gems included
```

After a code change run `bin/sandbox build` again; an open shell picks up the new install.
`bin/sandbox build --reset` removes the installed gems first, for a clean install. `bin/sandbox pwd`
prints the workspace directory. `bin/sandbox -h` lists the commands.

## What is isolated, and what is not

- **Isolated:** the installed gems and aethor's per-user state, data and cache (`XDG_*_HOME` point
  inside the sandbox). Its product root binding, skills and preferences never touch those of an aethor
  you installed yourself.
- **Shared:** Docker, the host tools, mise's runtimes and mkcert's local CA. `aethor implode` also
  prunes the Docker build cache of the machine. The sample pack's Compose project is named after the
  workspace (`sample`): stop a real workspace with the same name before starting the sandbox one.
- **Location:** `${XDG_CACHE_HOME:-~/.cache}/aethor/sandbox`. Set `AETHOR_SANDBOX` to move it.

## Installed-gem acceptance

`script/installed_gem_acceptance` builds the gem, installs it into a fresh RubyGems home with no
extension and no Bundler environment, and runs the local workflows. CI runs it too. Run it before a
release, or when you change packaging or the gemspec.

## What to check after a bulk change

After a rename or a move that touched many files: `grep -rn 'require_relative "\."' lib`, then run a
real command from the sandbox (`aethor help`, `aethor plan`, `aethor doctor`). The suite has passed
while a renamed constant was broken at run time.
