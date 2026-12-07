# frozen_string_literal: true

require_relative "../../../../support/process_runner"
require_relative "../../../../support/ruby_version"

module Aethor
  module Workspace
    module Apps
      module Contract
        module Standardize
          # Builds the `aethorify new` invocation and probes the host for `aethorify`
          # and MRI compatibility. `aethorify` is an external requirement: a gem
          # installed on its own, never a dependency of this gem.
          class AethorifyNew
            BINARY = "aethorify"

            class << self
              # @param dest [String] absolute destination path for the new app
              # @param flags [Array<String>] extra `aethorify new` options
              # @return [Array<String>] run it with +chdir: parent(dest)+
              def argv(dest, *flags)
                [BINARY, "new", File.basename(dest), *flags]
              end

              # @param dest [String]
              # @return [String] directory `aethorify new` runs in
              def chdir(dest)
                File.dirname(dest)
              end

              # @return [Symbol, nil]
              def ready_error
                return :missing_aethorify unless aethorify?
                return :ruby_mismatch unless ruby_compatible?

                nil
              end

              private

              def aethorify?
                ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).any? do |dir|
                  File.executable?(File.join(dir, BINARY))
                end
              end

              def ruby_compatible?
                major_minor(host_ruby) == major_minor(::Aethor::Support::RubyVersion.read)
              end

              def host_ruby
                result = ::Aethor::Support::ProcessRunner.capture("ruby", "-e", "print RUBY_VERSION")
                return "" unless result.success

                result.stdout.to_s.strip
              end

              def major_minor(version)
                version.to_s.split(".").first(2).join(".")
              end
            end
          end
        end
      end
    end
  end
end
