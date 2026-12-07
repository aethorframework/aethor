# frozen_string_literal: true

require_relative "../group"

module Aethor
  module Cli
    module Commands
      # Help section for general commands (+aethor doctor+, +aethor help+, …).
      class Root < Group
        class << self
          def namespace_description
            I18n.t("cli.commands.root.namespace_description")
          end

          def namespace_title
            I18n.t("cli.commands.root.namespace_title")
          end
        end
      end
    end
  end
end
