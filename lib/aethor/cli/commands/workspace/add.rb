# frozen_string_literal: true

require_relative "../../command"
require_relative "../../../config/entries/repository"
require_relative "../../../workspace/apps/app_new_target"
require_relative "../../../workspace/apps/app_resolver"
require_relative "../../../interactors/commands/workspace/add"
require_relative "../../../workspace/binding/installation_errors"
require_relative "../../../pipeline/pack/workspace/namespace"

module Aethor
  module Cli
    module Commands
      class Workspace
        # Adds a service to the workspace (`aethor add NAME | REMOTE`).
        #
        # A remote (+git@host:org/repo.git+) records an existing repository in
        # workspace.yml and runs init, which clones, renders and starts it. A name
        # scaffolds a new Rails microservice with aethorify. Both are
        # {Interactors::Commands::Workspace::Add}.
        class Add < Command
          SCOPE = "cli.commands.workspace.add"
          SUITE = %w[
            append-workspace
            refresh-image
            skills
          ].freeze

          class << self
            # Soft default for Thor +desc+ at class-load time. Must not fail closed
            # on Community installation binding mismatches — otherwise every CLI
            # verb (including +help+) crashes when +AETHOR_PRODUCT_ROOT+ points at a
            # non-bound pack. Genuine workspace verbs still enforce the binding.
            #
            # @return [String]
            def default_project_name
              Aethor::Pipeline::Pack::Workspace::Namespace.current
            rescue Errno::ENOENT,
                   Aethor::Pipeline::Pack::Workspace::ValidationError,
                   Aethor::Pipeline::Pack::ValidationError,
                   Aethor::Workspace::Binding::InstallationError
              "workspace"
            end
          end

          desc "add NAME|REMOTE", I18n.t("#{SCOPE}.desc", project_name: default_project_name)
          method_option :remote, type: :string, banner: "REMOTE", desc: I18n.t("#{SCOPE}.options.remote")
          method_option :dry_run, type: :boolean, default: false, desc: I18n.t("#{SCOPE}.options.dry_run")
          long_desc long_help(SCOPE)
          def add(target)
            return add_existing(target) if Config::Entries::Repository.valid_remote?(target)

            scaffold(target)
          end

          default_task :add

          private

          # @param remote [String]
          # @return [void]
          def add_existing(remote)
            app_alias = File.basename(Config::Entries::Repository.slug_from_remote(remote))
            if Aethor::Workspace::Apps::AppResolver.known?(app_alias)
              raise Thor::Error, I18n.t("#{SCOPE}.errors.alias_taken")
            end

            run_interactor(Interactors::Commands::Workspace::Add, app_alias:, remote:, existing: true)
          end

          # @param app_alias [String]
          # @return [void]
          def scaffold(app_alias)
            target = resolved_target(app_alias)
            return announce_dry_run(target) if options[:dry_run]

            run_interactor(Interactors::Commands::Workspace::Add, **target.pipeline_context)
          end

          # @param app_alias [String]
          # @return [Aethor::Workspace::Apps::AppNewTarget::Target]
          # @raise [Thor::Error]
          def resolved_target(app_alias)
            outcome = Aethor::Workspace::Apps::AppNewTarget.resolve(app_alias:, remote: options[:remote])
            return outcome.last if outcome.is_a?(Array)

            raise Thor::Error, I18n.t("#{SCOPE}.errors.#{outcome}")
          end

          # @param target [Aethor::Workspace::Apps::AppNewTarget::Target]
          # @return [void]
          def announce_dry_run(target)
            say_status(:ok, I18n.t("#{SCOPE}.dry_run.dest", dest: target.dest), :cyan)
            say_status(:ok, I18n.t("#{SCOPE}.dry_run.argv", argv: target.aethorify_argv), :cyan)
            say_status(:ok, I18n.t("#{SCOPE}.dry_run.yaml"), :cyan)
            say(target.yaml_snippet)
            say_status(:ok, I18n.t("#{SCOPE}.dry_run.suite", verbs: SUITE.join(", ")), :cyan)
          end
        end
      end
    end
  end
end
