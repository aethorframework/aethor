# frozen_string_literal: true

require_relative "../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Concerns
      # Ensures the runtime's engine before stack bring-up: its packages and an optional start, for an engine aethor
      # installs and starts ({Pipeline::Runtime::HostHooks#engine}).
      #
      # Including classes read +context.start_engine+ (CLI-resolved).
      # Only the outcome of a start attempt is announced. An engine that is down with no start
      # asked for (+:skipped+) is explained once by the caller, which knows what it skips
      # (`SoftStart`, `aethor up`, `aethor doctor`).
      # +:permission_denied+ warns once without dumping remediation (deferred to
      # the +aethor init+ socket consent band / doctor).
      module EngineEnsure
        SCOPE = "interactors.concerns.engine_ensure"

        private

        # @return [Pipeline::Runtime::EngineResult]
        def ensure_engine!
          runtime = Pipeline::Runtime::PlatformStack.runtime_adapter
          result = runtime.engine.ensure_engine(start: start_engine?)
          announce_engine(result, runtime.display_name)
          result
        end

        def start_engine?
          context.start_engine == true
        end

        def announce_engine(result, runtime)
          case result.status
          when :started
            say_status(:ok, I18n.t("#{SCOPE}.started", runtime:), :green)
          when :permission_denied, :failed
            say_status(:warn, result.warning_message(SCOPE, runtime:), :yellow)
            result.announce_resolution_steps.each { |step| say_status(:warn, step, :yellow) }
          end
        end
      end
    end
  end
end
