# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../config/entries/repository"
require_relative "../../../pipeline/pack/workspace/schema"
require_relative "../../../workspace/apps/contract/standardize/workspace_append"

module Aethor
  module Interactors
    module Steps
      module Workspace
        # Records the repositories of +aethor init REMOTE...+ in workspace.yml.
        #
        # +context.replace_sample+ drops the services of a pack seeded in this run
        # (the sample's repository is not real); otherwise the repositories are
        # appended and a name that is already listed is skipped with a warning.
        # Each service is named after its repository (+git@host:org/orders.git+ → +orders+).
        class DeclareRepositories < Base
          SCOPE = "interactors.steps.workspace.declare_repositories"
          SERVICES_HEADER = /^services:[ \t]*$/

          def call
            invalid = invalid_remotes
            return fail_invalid(invalid) if invalid.any?

            drop_sample_services if context.replace_sample
            remotes.each { |remote| declare(remote) }
          end

          private

          def remotes
            Array(context.remotes)
          end

          def invalid_remotes
            remotes.reject { |remote| Config::Entries::Repository.valid_remote?(remote) }
          end

          def path
            @_path ||= Pipeline::Pack::Workspace::Schema.config_path
          end

          # The sample pack ends with its +services:+ map.
          def drop_sample_services
            body = File.read(path)
            header = body.match(SERVICES_HEADER)
            File.write(path, "#{body[0, header.end(0)]}\n") if header
          end

          def declare(remote)
            name = File.basename(Config::Entries::Repository.slug_from_remote(remote))
            status =
              Aethor::Workspace::Apps::Contract::Standardize::WorkspaceAppend
                .new(path:, app_alias: name, remote:)
                .write
                .status
            return say_status(:ok, translate(:declared, name:), :green) if status == :changed

            say_status(:warn, translate(status, name:), :yellow)
          end

          # The command prints the error once (Cli::Concerns::Execution).
          def fail_invalid(invalid)
            context.fail!(error: translate(:invalid_remote, remotes: invalid.join(", ")))
          end
        end
      end
    end
  end
end
