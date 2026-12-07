# frozen_string_literal: true

module Aethor
  module Cli
    module Concerns
      # The one question of +aethor doctor --fix+, asked after it listed the repairs. +--yes+ accepts them.
      module ResolvesRepairs
        SCOPE = "cli.concerns.resolves_repairs"

        # @return [Symbol] +:accepted+, +:declined+, or +:unattended+ (no terminal and no +--yes+)
        def apply_repairs
          return :accepted if force_flag?
          return :unattended unless interactive?

          prompt.yes?(I18n.t("#{SCOPE}.confirm")) ? :accepted : :declined
        end
      end
    end
  end
end
