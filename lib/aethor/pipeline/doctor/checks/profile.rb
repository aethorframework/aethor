# frozen_string_literal: true

require_relative "../../product_root"
require_relative "../../pack/active_profile"
require_relative "../../pack/errors"
require_relative "../../pack/loader"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates the active local pack profile selection.
        class Profile
          SCOPE = "pipeline.doctor.checks.profile"

          class << self
            # @return [Symbol]
            def id
              :profile
            end

            # @return [Finding]
            def call
              name = validated_pack_profile
              Base.ok(id, I18n.t("#{SCOPE}.ok", name:), note: I18n.t("#{SCOPE}.note", name:))
            rescue ::Aethor::Pipeline::Pack::ValidationError => error
              Base.error(id, error.message, I18n.t("#{SCOPE}.resolution"))
            end

            private

            def validated_pack_profile
              root = ProductRoot.current
              stage = ::Aethor::Pipeline::Pack::Loader.load(root).local_configuration
              name = ::Aethor::Pipeline::Pack::ActiveProfile.name(root, configuration: stage)
              unless stage.profile?(name)
                raise ::Aethor::Pipeline::Pack::ValidationError, ["profile #{name} not found in local stage"]
              end

              name
            end
          end
        end
      end
    end
  end
end
