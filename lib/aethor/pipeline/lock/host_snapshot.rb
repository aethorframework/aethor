# frozen_string_literal: true

require_relative "../../config/package_manager"
require_relative "../../config/runtime_manager"
require_relative "../../config/pack_sources"
require_relative "document"

module Aethor
  module Pipeline
    module Lock
      # Captures pinned host workstation tool state for aethor.lock.
      class HostSnapshot
        class << self
          # @return [Document::Host]
          def capture
            new.capture
          end

          # @param tool [Aethor::Config::Entries::Tool]
          # @return [String, nil]
          def pinned_version_for(tool)
            declared = tool.version
            return declared if declared
            return unless Aethor::Config::PackageManager.available?

            formula = tool.formula
            Aethor::Config::PackageManager.version(formula) if formula.is_a?(String)
          end
        end

        # @return [Document::Host]
        def capture
          Document::Host.new(
            package_manager: Aethor::Config::PackageManager.name,
            runtime_manager: Aethor::Config::RuntimeManager.name,
            tools: build_tools,
          )
        end

        private

        # @return [Hash{String => Document::HostToolEntry}]
        def build_tools
          Aethor::Config::PackSources.host_tools.to_h do |tool|
            [tool.name, Document::HostToolEntry.new(version: self.class.pinned_version_for(tool))]
          end
        end
      end
    end
  end
end
