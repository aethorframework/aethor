# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../compose_file_args"
require_relative "../schema"
require_relative "../../../support/process_runner"
require_relative "compose_inspector"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # Image identity for a running Compose service (`compose images -q`).
        module ImageDigest
          class << self
            # Prefer full +sha256:…+ image IDs; returns +nil+ when absent/unreadable.
            #
            # @param service [String]
            # @return [String, nil]
            def call(service:)
              name = service.to_s.strip
              return if name.empty?

              digest = ComposeInspector.with_artifact { capture(name) }
              digest if digest.is_a?(String)
            end

            private

            # @param service [String]
            # @return [String, nil]
            def capture(service)
              adapter = Aethor::Adapters::Registry.find(:runtime, RuntimeProbe.runtime_id)
              return unless adapter

              result = Support::ProcessRunner.capture(*adapter.compose_cli, *argv(service))
              normalize(result.stdout) if result.success
            end

            def argv(service)
              Aethor::Pipeline::Runtime::ComposeFileArgs.build(
                artifact_path: ComposeInspector.compose_path,
                trailing: ["images", "-q", service],
              )
            end

            # @param stdout [String]
            # @return [String, nil]
            def normalize(stdout)
              text = stdout.to_s.lines.map(&:strip).reject(&:empty?).first.to_s
              return if text.empty?

              text.start_with?("sha256:") ? text : "sha256:#{text}"
            end
          end
        end
      end
    end
  end
end
