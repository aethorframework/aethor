# frozen_string_literal: true

require_relative "../../pipeline/runtime/compose_file_args"
require_relative "../../support/process_runner"

module Aethor
  module Adapters
    module Runtime
      # What a runtime whose Compose gives +config --hash+ answers for drift (+extend+ it in the adapter): the hash of
      # each service's configuration in a Compose file (+compose config --hash '*'+, one +service hash+ per line), and
      # the label Compose puts that hash in on a container it creates (+com.docker.compose.config-hash+).
      module ComposeConfigHashes
        LABEL = "com.docker.compose.config-hash"

        # What +compose config --hash+ printed, as the hash of each service.
        module Output
          module_function

          # @param result [Support::ProcessRunner::CaptureResult]
          # @return [Hash{String => String}, nil] one entry per +service hash+ line; nil when Compose failed
          def read(result)
            result.stdout.to_s.lines.map(&:split).select { |words| words.size == 2 }.to_h if result.success
          end
        end

        # @param artifact_path [String, Pathname] the Compose file
        # @return [Hash{String => String}, nil] the hash of each service; nil when Compose does not say
        def config_hashes(artifact_path)
          Output.read(
            Support::ProcessRunner.capture(
              *compose_cli,
              *Pipeline::Runtime::ComposeFileArgs.build(artifact_path:, trailing: %w[config --hash *]),
            ),
          )
        end

        # @return [String] the label of a container that holds the hash of the configuration it was created from
        def config_hash_label = LABEL
      end
    end
  end
end
