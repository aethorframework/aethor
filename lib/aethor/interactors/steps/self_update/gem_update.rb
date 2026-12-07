# frozen_string_literal: true

require "rbconfig"

require_relative "../../../adapters/hooks"
require_relative "../../../adapters/registry"
require_relative "../../../support/process_runner"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Runs +gem update+ with the gem command of the running Ruby, and refreshes the shims of the
        # runtime manager that installed that Ruby, when one did.
        class GemUpdate
          PERMISSION_ERROR = /FilePermissionError|permission denied|don't have write permissions/i

          # Outcome of {#call}: +:updated+, +:permission_denied+ or +:failed+, with the output.
          Result = Data.define(:status, :output) do
            class << self
              # @param capture [Support::ProcessRunner::CaptureResult]
              # @return [Result]
              def from(capture)
                output = "#{capture.stdout}#{capture.stderr}"
                new(status: { true => :updated }.fetch(capture.success) { failure_status(output) }, output:)
              end

              private

              def failure_status(output)
                output.match?(PERMISSION_ERROR) ? :permission_denied : :failed
              end
            end
          end

          # @param runner [#capture, #call] defaults to {Support::ProcessRunner}
          # @param ruby [String] the running Ruby
          # @param bindir [String] directory holding the running Ruby's +gem+ executable
          def initialize(runner: Support::ProcessRunner, ruby: RbConfig.ruby, bindir: RbConfig::CONFIG["bindir"])
            @runner = runner
            @ruby = ruby
            @bindir = bindir
          end

          # @return [Array<String>] argv prefix that runs the gem command of the running Ruby
          def gem_command
            [@ruby, File.join(@bindir, "gem")]
          end

          # @param names [Array<String>] in update order
          # @return [Result]
          def call(names)
            Result.from(@runner.capture(*gem_command, "update", *names))
          end

          # @return [Class, nil] the runtime manager that installed the running Ruby
          def ruby_manager
            Aethor::Adapters::Registry.all(:runtime_managers).find { |manager| manages_ruby?(manager) }
          end

          # @return [Boolean] whether a runtime manager installed the running Ruby
          def managed_ruby?
            Aethor::Adapters::Registry.all(:runtime_managers).any? { |manager| manages_ruby?(manager) }
          end

          # @param manager [Class]
          # @return [Boolean]
          def manages_ruby?(manager)
            Aethor::Adapters::Hooks.call(manager, :manages_ruby?, @ruby) == true
          end

          # @return [Boolean]
          def reshim
            @runner.call(*ruby_manager.reshim_command)
          end
        end
      end
    end
  end
end
