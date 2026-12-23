# frozen_string_literal: true

require_relative "../../lock/parser"
require_relative "../../lock/errors"
require_relative "../../lock/schema"
require_relative "../../runtime/platform_stack"
require_relative "../next_step"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Finds what the workspace left under a former +metadata.name+ ({Runtime::PlatformStack::Leftovers}):
        # images and databases, which `aethor doctor --fix` deletes after asking, and the volumes of the name
        # +aethor.lock+ still records, which it only lists, with the command to delete them.
        class FormerNameLeftovers
          SCOPE = "pipeline.doctor.checks.former_name_leftovers"

          class << self
            # @return [Symbol]
            def id
              :former_name_leftovers
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              found = ::Aethor::Pipeline::Runtime::PlatformStack.leftovers(former: locked_name)
              return Base.ok(id, I18n.t("#{SCOPE}.ok")) unless found.any?

              finding(found)
            end

            private

            # @param found [Runtime::PlatformStack::Leftovers::Found]
            # @return [Finding]
            def finding(found)
              details = details(found)
              Base.warning(
                id, details.join("; "), volume_step(found),
                details:, repairs: found.removable? ? [:remove_leftovers] : []
              )
            end

            # @param found [Runtime::PlatformStack::Leftovers::Found]
            # @return [Array<String>]
            def details(found)
              { images: found.images, databases: found.databases, volumes: found.volumes }.filter_map do |kind, items|
                I18n.t("#{SCOPE}.#{kind}", items: items.join(", "), former: found.former) unless items.empty?
              end
            end

            # @param found [Runtime::PlatformStack::Leftovers::Found]
            # @return [NextStep, nil] the command that deletes the volumes, for the user to run
            def volume_step(found)
              volumes = found.volumes
              return if volumes.empty?

              NextStep.new(
                action: ::Aethor::Pipeline::Runtime::PlatformStack.remove_volumes_command(volumes),
                purpose: I18n.t("#{SCOPE}.volume_purpose", former: found.former),
              )
            end

            # @return [String, nil] +metadata.workspace+ of +aethor.lock+, the name the workspace had when the
            #   lock was written
            def locked_name
              path = ::Aethor::Pipeline::Lock::Schema.path
              ::Aethor::Pipeline::Lock::Parser.load(path).metadata.workspace if File.file?(path)
            rescue ::Aethor::Pipeline::Lock::ValidationError
              nil
            end
          end
        end
      end
    end
  end
end
