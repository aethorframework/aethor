# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../../support/process_runner"
require_relative "../../../workspace/repositories/repository_catalog"
require_relative "../../pack/workspace/errors"
require_relative "../../pack/workspace/namespace"
require_relative "../../product_root"
require_relative "../compose_file_args"
require_relative "../registry"
require_relative "compose_inspector"
require_relative "runtime_probe"
require_relative "../../bound_adapters"

module Aethor
  module Pipeline
    module Runtime
      class PlatformStack
        # What this workspace left on the machine under a former +metadata.name+: the images it built for
        # this product root under another name, the databases of its services under another name in its own
        # database, and the volumes of the former name recorded in +aethor.lock+. Images and databases can
        # only be this workspace's, so they can be removed; volumes carry no owner, so they are only listed.
        module Leftovers
          # @!attribute former [String, nil] the former name the volumes are listed for
          Found = Data.define(:images, :databases, :volumes, :former) do
            # @return [Boolean] whether there is something {Leftovers.remove} deletes
            def removable?
              !(images.empty? && databases.empty?)
            end

            # @return [Boolean]
            def any?
              removable? || !volumes.empty?
            end
          end

          NONE = Found.new(images: [], databases: [], volumes: [], former: nil)

          class << self
            # @param former [String, nil] the name the workspace had before (+metadata.workspace+ of the lock)
            # @return [Found] nothing when the runtime is not reachable or workspace.yml has no valid name
            def find(former: nil)
              return NONE unless RuntimeProbe.available?

              name = Pack::Workspace::Namespace.current
              found_for(name, (former unless former == name))
            rescue Pack::Workspace::ValidationError
              NONE
            end

            # Deletes the images and databases of +found+; its volumes stay.
            #
            # @param found [Found]
            # @return [Array<String>] what could not be deleted
            def remove(found)
              images = found.images
              failed = images.empty? || adapter.remove_images(images) ? [] : images
              failed + found.databases.reject { |database| Databases.drop(database) }
            end

            # @param volumes [Array<String>]
            # @return [String] the command that deletes them, for the user to run
            def remove_volumes_command(volumes)
              adapter.remove_volumes_command(volumes).join(" ")
            end

            private

            # @param name [String] the current workspace name
            # @param former [String, nil] a former name, for its volumes
            # @return [Found]
            def found_for(name, former)
              Found.new(
                images: adapter.leftover_images(root: ProductRoot.current, name:),
                databases: Databases.stale(name),
                volumes: former ? adapter.project_volumes(former) : [],
                former:,
              )
            end

            def adapter
              Registry.fetch(RuntimeProbe.runtime_id)
            end
          end

          # The databases of the workspace's services under another workspace name, in the database
          # service of its own stack. An app's database is +<workspace>_<service>_development+.
          module Databases
            SUFFIX = "_development"
            NOT_RENDERED = Support::ProcessRunner::CaptureResult.new(success: false, stdout: "", stderr: "")

            class << self
              # @param name [String] the current workspace name
              # @return [Array<String>] none when the database service is not running
              def stale(name)
                services = Workspace::Repositories::RepositoryCatalog.entries.map(&:name)
                return [] if services.empty?

                pattern = /\A(?<workspace>.+)_(?:#{Regexp.union(services).source})#{SUFFIX}\z/
                list.select { |database| former_workspace?(database.match(pattern), name) }
              end

              # @param database [String]
              # @return [Boolean]
              def drop(database)
                run(adapter.drop_database_command(database)).success
              end

              private

              def former_workspace?(match, name)
                match ? match[:workspace] != name : false
              end

              def list
                result = run(adapter.list_databases_command)
                result.success ? result.stdout.lines.map(&:strip).reject(&:empty?) : []
              end

              # @param command [Array<String>]
              # @return [Support::ProcessRunner::CaptureResult] unsuccessful when nothing is rendered
              def run(command)
                path = ComposeInspector.compose_path
                return NOT_RENDERED unless File.file?(path)

                Support::ProcessRunner.capture(*exec_argv(path, command))
              end

              # @param path [String] the platform Compose file
              # @param command [Array<String>]
              # @return [Array<String>] +compose exec+ of +command+ in the database service
              def exec_argv(path, command)
                trailing = ["exec", "-T", adapter.module_name, *command]
                [
                  *Registry.fetch(RuntimeProbe.runtime_id).compose_cli,
                  *ComposeFileArgs.build(artifact_path: path, trailing:),
                ]
              end

              def adapter
                Aethor::Pipeline::BoundAdapters.for(:database)
              end
            end
          end
        end
      end
    end
  end
end
