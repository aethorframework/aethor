# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../config/host_file"
require_relative "../../../pipeline/pack/migration/defaults"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # First step of +aethor init+: writes into +host.yml+ the host's choices it does not make yet, from aethor's
        # packaged defaults (+examples/host.yml+), before anything reads the workspace's configuration, which needs
        # them. A choice the file makes stays.
        class WriteHostDefaults < ::Aethor::Interactors::Base
          # @return [void]
          def call
            say_status(:update, label, :green) unless written.empty?
          end

          private

          # @return [Array<String>] the choices it wrote
          def written
            @written ||= Pipeline::Pack::Migration::Defaults.write_host!
          end

          def label
            "#{Config::HostFile.default.path} (#{written.join(", ")})"
          end
        end
      end
    end
  end
end
