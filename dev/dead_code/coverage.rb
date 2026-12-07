# frozen_string_literal: true

# Starts SimpleCov with branch coverage for the dead code report. Require it before any file of lib/.
#
# Each run sets DEAD_CODE_COVERAGE to a name ("rspec", "verb:doctor"...). SimpleCov merges the runs by
# that name in tmp/dead_code/coverage, so the report sees the suite and the verb runs together.
require "simplecov"

SimpleCov.start do
  root File.expand_path("../..", __dir__)
  coverage_dir "tmp/dead_code/coverage"
  command_name ENV.fetch("DEAD_CODE_COVERAGE", "rspec")
  enable_coverage :branch
  merging true
  merge_timeout 86_400
  formatter SimpleCov::Formatter::SimpleFormatter
  skip { |source| !source.filename.start_with?(File.join(SimpleCov.root, "lib/")) }
end
