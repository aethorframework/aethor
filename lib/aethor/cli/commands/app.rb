# frozen_string_literal: true

require_relative "../group"

module Aethor
  module Cli
    module Commands
      # Help section for commands on one application (+aethor shell+, +aethor test+, …).
      class App < Group
        class << self
          def namespace_description
            I18n.t("cli.commands.app.namespace_description")
          end

          def namespace_title
            I18n.t("cli.commands.app.namespace_title")
          end
        end
      end
    end
  end
end
