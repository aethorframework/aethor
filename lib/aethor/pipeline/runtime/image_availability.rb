# frozen_string_literal: true

require_relative "../../support/process_runner"
require_relative "manifest_probe"

module Aethor
  module Pipeline
    module Runtime
      # Tells whether a container image can be used.
      #
      # * +:local+: the image is already on this machine (asked through the runtime CLI).
      # * +:remote+: the registry has it (it can be pulled).
      # * +:missing+: the registry answered that the image or tag does not exist.
      # * +:unknown+: the registry could not be asked (offline, auth, timeout).
      #
      # The registry is asked directly with {ManifestProbe}. Only when it needs credentials does
      # the check fall back to +<cli> manifest inspect+, which uses the runtime's own logins.
      class ImageAvailability
        NOT_FOUND = /manifest unknown|no such manifest|not found|does not exist|name unknown/i
        # Seconds to wait for +<cli> manifest inspect+ before calling an image +:unknown+.
        REGISTRY_TIMEOUT = 30

        class << self
          # @param text [String]
          # @return [String] last non-blank line of +text+ (empty when there is none)
          def last_line(text)
            text.lines.map(&:strip).reject(&:empty?).last.to_s
          end

          # @param message [String] output of a failed +<cli> manifest inspect+
          # @return [ManifestProbe::Answer]
          def cli_answer(message)
            status = NOT_FOUND.match?(message) ? :missing : :unknown
            ManifestProbe::Answer.new(status:, reason: last_line(message))
          end
        end

        # @param cli [String] runtime CLI name
        # @param runner [#capture]
        # @param probe [#call] registry probe returning a {ManifestProbe::Answer}
        # @param registry [ImageRegistry, nil] the runtime's registry of unqualified names
        def initialize(cli, runner: Support::ProcessRunner, probe: ManifestProbe, registry: nil)
          @cli = cli
          @runner = runner
          @ask = ->(image) { probe.call(image, registry:) }
          @answers = {}
        end

        # @param image [String]
        # @return [Boolean] whether the image is already on this machine
        def local?(image)
          @runner.capture(@cli, "image", "inspect", image).success
        end

        # @param image [String]
        # @return [Symbol] +:local+, +:remote+, +:missing+ or +:unknown+
        def status(image)
          return :local if local?(image)

          answer = @ask.call(image)
          return inspect_with_cli(image) if answer.status == :credentials_required

          remember(image, answer)
        end

        # @param image [String]
        # @return [String, nil] the registry's answer when {#status} was not +:remote+
        def reason(image)
          @answers[image]&.explanation
        end

        private

        def inspect_with_cli(image)
          result = @runner.capture(@cli, "manifest", "inspect", image, timeout: REGISTRY_TIMEOUT)
          return :remote if result.success

          remember(image, self.class.cli_answer("#{result.stdout}#{result.stderr}"))
        end

        def remember(image, answer)
          (@answers[image] = answer).status
        end
      end
    end
  end
end
