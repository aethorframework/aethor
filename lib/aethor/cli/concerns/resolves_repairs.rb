# frozen_string_literal: true

module Aethor
  module Cli
    module Concerns
      # The questions of +aethor doctor --fix+: the one asked after it listed the repairs, and the one asked
      # before it deletes what a former workspace name left. +--yes+ accepts them.
      module ResolvesRepairs
        SCOPE = "cli.concerns.resolves_repairs"

        # @return [Symbol] +:accepted+, +:declined+, or +:unattended+ (no terminal and no +--yes+)
        def apply_repairs
          return :accepted if force_flag?
          return :unattended unless interactive?

          prompt.yes?(I18n.t("#{SCOPE}.confirm")) ? :accepted : :declined
        end

        # Asked after the list of images and databases; Enter is no, since a database holds data.
        #
        # @return [Symbol] +:accepted+, +:declined+, or +:unattended+ (no terminal and no +--yes+)
        def remove_leftovers
          return :accepted if force_flag?
          return :unattended unless interactive?

          prompt.yes?(I18n.t("#{SCOPE}.remove_leftovers"), default: false) ? :accepted : :declined
        rescue TTY::Reader::InputInterrupt
          :declined
        end
      end
    end
  end
end
