# frozen_string_literal: true

require_relative "../../graph/builder"
require_relative "../../lock/parser"
require_relative "../../lock/schema"
require_relative "../../runtime/image_availability"
require_relative "../../runtime/registry"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Checks that every image pinned in aethor.lock is on this machine or on its registry.
        #
        # An image the registry says does not exist is an error (the stack cannot start that
        # module). An image that cannot be checked (offline) is a warning. Without a lock or a
        # reachable runtime the check is skipped.
        class Images
          SCOPE = "pipeline.doctor.checks.images"

          class << self
            # @return [Symbol]
            def id
              :images
            end

            # @return [Symbol]
            def section = :containers

            # @return [Finding]
            def call
              unless File.file?(::Aethor::Pipeline::Lock::Schema.path)
                return Base.ok(id, I18n.t("#{SCOPE}.ok_no_lock"))
              end

              runtime_id = available_runtime_id
              return Base.ok(id, I18n.t("#{SCOPE}.ok_no_runtime")) unless runtime_id

              registry = ::Aethor::Pipeline::Runtime::Registry.fetch(runtime_id)&.image_registry
              finding_for(locked_images, ::Aethor::Pipeline::Runtime::ImageAvailability.new(runtime_id.to_s, registry:))
            end

            private

            # @return [Hash{String => String}] module name => image
            def locked_images
              ::Aethor::Pipeline::Lock::Parser.load.modules.transform_values(&:image).compact
            end

            def available_runtime_id
              runtime_id = ::Aethor::Pipeline::Graph::Builder
                             .build_defaults
                             .node("runtime:platform")
                             &.payload
                             &.implementation
                             &.to_sym
              runtime_id if runtime_id && ::Aethor::Pipeline::Runtime::Registry.available?(runtime_id)
            end

            def finding_for(images, availability)
              statuses = images.group_by { |_name, image| availability.status(image) }
              return missing_finding(statuses[:missing]) if statuses.key?(:missing)
              return unknown_finding(statuses[:unknown], availability) if statuses.key?(:unknown)

              available_finding(images.size)
            end

            def available_finding(count)
              Base.ok(id, I18n.t("#{SCOPE}.ok", count:), note: I18n.t("#{SCOPE}.note", count:))
            end

            def missing_finding(pairs)
              Base.error(id, I18n.t("#{SCOPE}.missing", images: listing(pairs)), I18n.t("#{SCOPE}.missing_resolution"))
            end

            def unknown_finding(pairs, availability)
              message = I18n.t("#{SCOPE}.unknown", images: listing(pairs))
              details = [message, *registry_answer(pairs, availability)]
              Base.warning(id, message, I18n.t("#{SCOPE}.unknown_resolution"), details:)
            end

            # @return [Array<String>] what the registry answered about the first image it answered for
            def registry_answer(pairs, availability)
              reason = pairs.map { |_name, image| availability.reason(image).to_s }.find { |text| !text.empty? }
              reason ? [I18n.t("#{SCOPE}.unknown_reason", reason:)] : []
            end

            def listing(pairs)
              pairs.map { |name, image| "#{name} (#{image})" }.join(", ")
            end
          end
        end
      end
    end
  end
end
