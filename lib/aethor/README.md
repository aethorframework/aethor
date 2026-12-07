# lib/aethor

The gem, in three layers and the parts they use. A command flows top to bottom:

| Layer | Directory | What it holds |
|---|---|---|
| 1. What the user types | `cli/` | One Thor class per verb (`cli/commands/<group>/<verb>.rb`) |
| 2. What a command does | `interactors/` | One organizer per verb at the same path (`interactors/commands/...`), steps by topic |
| 3. The product | `pipeline/` | The stages, in order: pack, modules, resolution, graph, networking, observability, rendering, reconcile, runtime; lock and doctor over all |

Around them:

| Directory | What it holds |
|---|---|
| `workspace/` | The user's checkouts: apps, repositories, skills, installation binding |
| `host/` | The machine: tool catalog and installer, the checks behind host changes |
| `adapters/` | Every interchangeable tool, found through `adapters/registry.rb` |
| `presenters/` | How results and guidance read |
| `config/` | User preferences and the facades over the chosen host adapters |
| `extensions/` | The extension API |
| `boot/` | Start-up: extensions, locales, then the CLI |
| `support/` | Helpers with no domain knowledge |

To find the logic of `aethor plan`: `cli/commands/local/plan.rb` reads the arguments,
`interactors/commands/local/plan.rb` runs it, and `pipeline/reconcile/` plans. Every directory has a
README saying what goes in it. Strings live in `config/locales/` at the path of the file that uses them.
