# frozen_string_literal: true

module Aethor
  module Pipeline
    module Pack
      # Shape checks for a raw binding mapping from a configuration profile.
      module BindingValidation
        module_function

        # @param raw [Object]
        # @return [Array<String>]
        def errors(raw)
          return ["binding must be a mapping"] unless raw.is_a?(Hash)

          exclusive_errors(raw)
        end

        def exclusive_errors(raw)
          has_module = !raw[:module].to_s.empty?
          has_provider = !raw[:provider].to_s.empty?
          return ["binding requires module or provider"] unless has_module || has_provider
          return ["binding module and provider are mutually exclusive"] if has_module && has_provider

          []
        end
      end
    end
  end
end
