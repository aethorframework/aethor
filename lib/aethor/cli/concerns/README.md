# CLI concerns

Mixins several Thor commands share: running an interactor and printing its error once (`execution.rb`),
prompts (`interaction.rb`), help presentation, reconcile options, and the `resolves_*` concerns that
turn options and answers into values (an application, consent, a package manager).

- **Goes here:** argument and consent resolution used by more than one verb.
- **Not here:** sequencing steps; that is an interactor's job.
