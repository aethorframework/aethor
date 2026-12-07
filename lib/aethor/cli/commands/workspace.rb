# frozen_string_literal: true

require_relative "../group"

module Aethor
  module Cli
    module Commands
      # Help section for workspace lifecycle commands (+aethor init+, +aethor add+, +aethor remove+, +aethor sync+).
      class Workspace < Group
        class << self
          def namespace_description
            I18n.t("cli.commands.workspace.namespace_description")
          end

          def namespace_title
            I18n.t("cli.commands.workspace.namespace_title")
          end
        end
      end
    end
  end
end
