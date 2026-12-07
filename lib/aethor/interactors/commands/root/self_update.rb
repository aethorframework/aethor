# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../support/install_kind"
require_relative "../../steps/self_update/bundler"
require_relative "../../steps/self_update/checkout"
require_relative "../../steps/self_update/rubygems"

module Aethor
  module Interactors
    module Commands
      module Root
        # Updates aethor the way it was installed (`aethor self-update [--check]`).
        #
        # A RubyGems install runs +gem update+, a Bundler install prints the +bundle update+
        # command, and a development checkout pulls and runs +bundle install+. Nothing runs
        # in the background.
        class SelfUpdate < ::Aethor::Interactors::Base
          SCOPE = "interactors.commands.root.self_update"
          STEPS = {
            rubygems: Steps::SelfUpdate::Rubygems,
            bundler: Steps::SelfUpdate::Bundler,
            checkout: Steps::SelfUpdate::Checkout,
          }.freeze

          def call
            install_kind = (context.install_kind ||= Support::InstallKind.new)
            step = STEPS[install_kind.kind]
            context.fail!(error: translate(:unknown_install)) unless step

            step.call!(context)
          end
        end
      end
    end
  end
end
