# frozen_string_literal: true

require_relative "../../pack/workspace/parser"
require_relative "../../pack/workspace/errors"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates pack `.aethor/workspace.yml`.
        class Workspace
          SCOPE = "pipeline.doctor.checks.workspace"

          class << self
            # @return [Symbol]
            def id
              :workspace
            end

            # @return [Finding]
            def call
              ::Aethor::Pipeline::Pack::Workspace::Parser.load
              Base.ok(id, I18n.t("#{SCOPE}.ok"))
            rescue ::Aethor::Pipeline::Pack::Workspace::ValidationError => error
              Base.error(id, error.message, I18n.t("#{SCOPE}.resolution"))
            end
          end
        end
      end
    end
  end
end
