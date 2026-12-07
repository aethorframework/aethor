# Presenters

How results and guidance read: the reports of doctor and init (`report/`), the doctor report, profile labels, and the wording of consent and
remediation in `guidance/`.

- **Goes here:** building strings and printing results that several commands share.
- **Not here:** the predicates behind the guidance (`host/`) or strings of one step (its locale file).
- **Not here either:** the palette, logo, status-column writer, spinners and help layout. They live in the
  gem `aethor-cli-kit`; `support/kit.rb` gives it the version and the words of `aethor`.
