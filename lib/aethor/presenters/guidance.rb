# frozen_string_literal: true

module Aethor
  module Presenters
    # Shared I18n helpers for operator-copy Guidance presenters under {Guidance}.
    #
    # Leaf classes set +SCOPE+ (e.g. +"presenters.guidance.stack"+) and call
    # {.translate} from singleton methods via +include Guidance+.
    module Guidance
      # Singleton helpers mixed into Guidance leaf presenters via {.included}.
      module ClassMethods
        private

        # @param key [Symbol, String]
        # @return [Object] I18n translation for +SCOPE+
        def translate(key, **)
          I18n.t("#{scope}.#{key}", **)
        end

        # @return [String]
        def scope
          const_get(:SCOPE)
        end
      end

      class << self
        # @param base [Module]
        # @return [void]
        def included(base)
          base.extend(ClassMethods)
        end
      end
    end
  end
end
