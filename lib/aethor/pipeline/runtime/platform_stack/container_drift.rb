# frozen_string_literal: true

require "json"
require_relative "compose_inspector"
require_relative "runtime_probe"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # The services of the stack whose container runs an older configuration than the rendered Compose file gives
        # them: the hash the runtime labelled the container with differs from the one the file gives now (the
        # adapter's +config_hashes+ and +config_hash_label+). It lasts until +aethor up+ creates the container again.
        # A runtime that cannot say the hashes, a stack not rendered and a container with no label are not drift.
        module ContainerDrift
          # Keeps what a file gives while the file is the same (its path and mtime), since reading it runs Compose; the
          # live view of +aethor status+ asks every two seconds.
          class Kept
            def initialize
              @lock = Mutex.new
              @key = nil
              @value = nil
            end

            # @param key [Object] what says the file is the same
            # @yieldreturn [Object] what the file gives now
            # @return [Object] what it gave for +key+, read again when +key+ changed
            def fetch(key)
              @lock.synchronize do
                @value = yield unless key == @key
                @key = key
                @value
              end
            end
          end

          EXPECTED = Kept.new

          module_function

          # @param labels [Hash{String => String, nil}] the configuration hash of each service's container
          # @param expected [Hash{String => String}, nil] the hash the rendered file gives each service
          # @return [Array<String>] the services that run an older configuration, by name
          def of(labels, expected)
            return [] unless expected

            labels.select { |service, hash| hash && expected.fetch(service, hash) != hash }.keys.sort
          end

          # @param labels [Hash{String => String, nil}] the configuration hash of each service's container
          # @return [Array<String>] the services of the platform stack that run an older configuration
          def of_platform_stack(labels = running_labels)
            of(labels, expected_hashes)
          end

          # @return [Hash{String => String}, nil] the hashes of the rendered file, read once per version of it
          def expected_hashes
            path = ComposeInspector.compose_path
            return unless File.file?(path)

            EXPECTED.fetch([path, File.mtime(path)]) { read(path) }
          end

          # @return [Hash{String => String, nil}] the configuration hash of each running container, by service
          def running_labels
            outcome = ComposeInspector.status(output: :json)
            return {} unless outcome.is_a?(Array)

            documents(outcome.last).to_h { |data| [data["Service"].to_s, hash_in(data["Labels"])] }
          rescue JSON::ParserError
            {}
          end

          # @return [Hash{String => String}, nil]
          def read(path) = RuntimeProbe.adapter.config_hashes(path)

          # @param labels [String, nil] the labels of a container as +compose ps --format json+ gives them
          #   (+key=value+, joined by commas)
          # @return [String, nil] the hash of the configuration it was created from, in the runtime's label
          def hash_in(labels)
            label = RuntimeProbe.adapter.config_hash_label
            return unless label

            prefix = "#{label}="
            labels.to_s.split(",").find { |pair| pair.start_with?(prefix) }&.delete_prefix(prefix)
          end

          # compose prints an array, or one JSON document per line from version 2.21.
          def documents(text)
            text = text.to_s.strip
            text.start_with?("[") ? JSON.parse(text) : text.lines.map { |line| JSON.parse(line) }
          end
        end
      end
    end
  end
end
