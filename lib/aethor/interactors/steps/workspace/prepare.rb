# frozen_string_literal: true

require_relative "../../base"
require_relative "declare_repositories"
require_relative "rebind"
require_relative "seed"
require_relative "../../../pipeline/pack/initializer"
require_relative "../../../pipeline/product_root"
require_relative "../../../workspace/binding/installation_errors"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # First step of +aethor init+: make sure the product root holds a pack that
        # lists the services.
        #
        # A missing pack is created from the sample. With remotes (+aethor init REMOTE...+) the sample's
        # services are replaced by those repositories and init goes on. Without them, a terminal is asked
        # for the remote of the first service (blank stops); without a terminal init halts and says which
        # command to run. On an existing pack the remotes are appended.
        # +--rebind+ moves the installation binding to this product root. +--eject+ only writes the
        # packaged defaults the pack lacks, so they can be edited, and stops.
        class Prepare < Base
          SCOPE = "interactors.steps.workspace.prepare"

          def call
            return eject if options[:eject]
            return seed_pack unless Pipeline::ProductRoot.pack?

            rebind_here if options[:rebind]
            declare_repositories(replace_sample: false)
          end

          private

          # Writes the packaged example variants (`profiles/minimal.yml`) the pack lacks, and stops. Like every
          # other command on a pack, it
          # writes only into the workspace the installation is bound to.
          def eject
            return context.fail!(error: translate(:eject_needs_pack)) unless Pipeline::ProductRoot.pack?

            announce_ejected(Pipeline::Pack::Initializer.eject(Pipeline::ProductRoot.require_pack!))
            halt
          rescue Aethor::Workspace::Binding::InstallationError => error
            context.fail!(error: error.message)
          end

          # @param written [Array<String>] paths inside the pack
          def announce_ejected(written)
            written.each do |relative|
              say_status(:create, File.join(Pipeline::Pack::Schema::PACK_DIR_NAME, relative), :green)
            end
            say_status(:ok, translate(written.empty? ? :nothing_to_eject : :ejected), :cyan)
          end

          def seed_pack
            Seed.call!(context)
            ask_first_remote if remotes.empty?
            return declare_repositories(replace_sample: true) if remotes.any?

            say_status(:next, translate(:declare_services), :cyan)
            halt
          end

          # With a terminal, asks for the remote of the first service.
          def ask_first_remote
            remote = consent.first_remote
            context.remotes = [remote] if remote
          end

          def declare_repositories(replace_sample:)
            return if remotes.empty?

            context.replace_sample = replace_sample
            DeclareRepositories.call!(context)
          end

          # @return [Array<String>] the remotes given to the command
          def remotes
            Array(context.remotes)
          end

          def rebind_here
            context.target = Pipeline::ProductRoot.current
            Rebind.call!(context)
          end
        end
      end
    end
  end
end
