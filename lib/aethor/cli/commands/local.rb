# frozen_string_literal: true

require_relative "../group"

module Aethor
  module Cli
    module Commands
      # Help section for the local runtime (+aethor up+, +aethor status+, +aethor plan+, …).
      class Local < Group
        class << self
          def namespace_description
            I18n.t("cli.commands.local.namespace_description")
          end

          def namespace_title
            I18n.t("cli.commands.local.namespace_title")
          end
        end
      end
    end
  end
end
