# frozen_string_literal: true

module Aethor
  module Cli
    module Concerns
      # The questions about the services of the workspace: the remote of the first one (+aethor init+),
      # whether to delete the clone of one that leaves (+aethor remove --delete+) and whether to delete and
      # clone them all again (+aethor sync --fresh+).
      module ResolvesServices
        INIT_SCOPE = "cli.commands.workspace.init"
        REMOVE_SCOPE = "cli.commands.workspace.remove"
        SYNC_SCOPE = "cli.commands.workspace.sync"

        # @return [String, nil] the remote the person typed; nil when they left it blank or no terminal can
        #   answer
        def first_remote
          return unless interactive?

          answer = prompt.ask(I18n.t("#{INIT_SCOPE}.prompts.first_remote")).to_s.strip
          answer unless answer.empty?
        rescue TTY::Reader::InputInterrupt
          nil
        end

        # Enter means no: the clone may hold work that is not pushed. +--yes+ accepts.
        #
        # @param name [String] the service
        # @return [Boolean]
        def delete_clone?(name)
          return true if force_flag?
          return false unless interactive?

          prompt.yes?(I18n.t("#{REMOVE_SCOPE}.prompts.delete", name:), default: false)
        rescue TTY::Reader::InputInterrupt
          false
        end

        # Enter means no. +--yes+ accepts.
        #
        # @return [Symbol] +:accepted+, +:declined+, or +:unattended+ (no terminal and no +--yes+)
        def fresh_clones
          return :accepted if force_flag?
          return :unattended unless interactive?

          prompt.yes?(I18n.t("#{SYNC_SCOPE}.prompts.fresh"), default: false) ? :accepted : :declined
        rescue TTY::Reader::InputInterrupt
          :declined
        end
      end
    end
  end
end
