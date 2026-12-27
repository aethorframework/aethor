# frozen_string_literal: true

require "i18n"

module Aethor
  module Pipeline
    module Runtime
      # Outcome of a runtime engine's +ensure_engine+ ({HostHooks#engine}): +status+ (+:ok+, +:started+, +:skipped+,
      # +:permission_denied+, +:failed+, +:not_applicable+) and the availability probe behind it.
      EngineResult = Data.define(:status, :probe) do
        # @param scope [String]
        # @return [String]
        def warning_message(scope, **)
          detail = probe&.message.to_s
          return I18n.t("#{scope}.#{status}", **) if detail.empty?

          I18n.t("#{scope}.#{status}_detail", message: detail, **)
        end

        # @return [Array<String>]
        def resolution_steps
          Array(probe&.resolution)
        end

        # Steps safe to dump during ensure announce. Permission denied defers full
        # remediation to the init consent band / doctor.
        #
        # @return [Array<String>]
        def announce_resolution_steps
          status == :permission_denied ? [] : resolution_steps
        end
      end
    end
  end
end
