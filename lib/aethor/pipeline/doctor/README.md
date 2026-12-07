# Doctor

Health checks over every stage. `engine.rb` runs the built-in checks, then those extensions register;
`finding.rb` and `report.rb` are the results.

- **Goes here:** the check runner and its result types.
- **Not here:** the checks (`checks/`) or how the report prints (`presenters/doctor.rb`).
