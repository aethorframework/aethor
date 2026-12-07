# frozen_string_literal: true

module Aethor
  module Cli
    module Concerns
      # Declares the shared `--profile` option of the reconcile CLI verbs.
      module ReconcileOptions
        module_function

        # @param command_class [Class]
        # @param scope [String] I18n scope for option descriptions
        # @return [void]
        def declare!(command_class, scope)
          command_class.class_eval do
            method_option :profile,
              type: :string,
              aliases: "-p",
              banner: "NAME",
              desc: I18n.t("#{scope}.options.profile")
          end
        end
      end
    end
  end
end
