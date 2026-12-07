# frozen_string_literal: true

require_relative "../../pipeline/pack/active_profile"
require_relative "../../pipeline/pack/loader"
require_relative "../../pipeline/pack/schema"
require_relative "../../pipeline/product_root"

module Aethor
  module Presenters
    module Local
      # Builds printable local-stage profile labels for {Interactors::Steps::Profile::List}.
      class ProfileCatalog
        SCOPE = "presenters.local.profile_catalog"

        class << self
          # @return [Array<String>]
          def labels
            new(Pipeline::ProductRoot.require_pack!).labels
          end
        end

        # @param product_root [String]
        def initialize(product_root)
          @bundle = Pipeline::Pack::Loader.load(product_root)
          @active = Pipeline::Pack::ActiveProfile.name(product_root, configuration: @bundle.local_configuration)
        end

        # @return [Array<String>]
        def labels
          ordered_names.map { |name| label_for(name) }
        end

        private

        attr_reader :bundle, :active

        def ordered_names
          names = bundle.local_configuration.profiles.keys.map(&:to_s)
          default = Pipeline::Pack::Schema::DEFAULT_PROFILE_NAME
          [default, *(names - [default]).sort]
        end

        def label_for(name)
          return name unless name == active

          I18n.t("#{SCOPE}.marked", name: name, markers: I18n.t("#{SCOPE}.active"))
        end
      end
    end
  end
end
