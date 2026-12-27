# frozen_string_literal: true

require "bundler/setup"
require "rspec"
require "tmpdir"

REPO_ROOT = File.expand_path("..", __dir__)

# Coverage for the dead code report (dev/dead_code/report.rb); off in ordinary runs.
require_relative "../dev/dead_code/coverage" if ENV.key?("DEAD_CODE_COVERAGE")

$LOAD_PATH.unshift(File.join(REPO_ROOT, "vendor"))
$LOAD_PATH.unshift(File.join(REPO_ROOT, "lib"))

require "aethor/boot/community"

Dir[File.join(__dir__, "support", "**", "*.rb")].each { |support| require support }

RSpec.configure do |config|
  config.expect_with(:rspec) do |expectations|
    expectations.syntax = :expect
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with(:rspec) do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching(:focus)
  config.disable_monkey_patching!
  config.warnings = true
  config.default_formatter = "doc" if config.files_to_run.one?
  config.order = :random
  Kernel.srand(config.seed)

  config.define_derived_metadata do |metadata|
    metadata[:aggregate_failures] = true unless metadata.key?(:aggregate_failures)
  end

  # The palette is the one of a dark 256-color terminal, whatever terminal runs the suite: detecting it
  # would read COLORTERM and ask the real terminal for its background (OSC 11).
  config.before do
    AethorKit::Style.use_palette(AethorKit::Style::Palette.new(theme: :dark, truecolor: false))
  end

  # Each example gets its own XDG_CONFIG_HOME, so nothing reads or writes the person's host.yml and no example sees
  # another's. It holds the host.yml aethor init writes (the packaged choices); +:without_host_file+ leaves it out.
  config.around do |example|
    Dir.mktmpdir("aethor-config-home") do |config_home|
      previous = ENV.fetch("XDG_CONFIG_HOME", nil)
      ENV["XDG_CONFIG_HOME"] = config_home
      HostFileSeed.call(config_home) unless example.metadata[:without_host_file]
      example.run
    ensure
      ENV["XDG_CONFIG_HOME"] = previous
    end
  end
end
