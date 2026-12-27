# frozen_string_literal: true

require_relative "../pipeline/pack/local_source"

module Aethor
  module Extensions
    # What the selected profile of a workspace runs for each capability: +capabilities+ of +workspace.yml+ with the
    # variant this machine selected applied, for an extension that reads the kind it added
    # ({Extension#capability_kind}). A capability the profile turns off (+false+) or the workspace does not declare
    # is absent. Read-only; it does not change the current product root.
    module Capabilities
      module_function

      # @param product_root [String, Pathname]
      # @param name [Symbol, String] a capability
      # @return [Object, nil] what the profile resolves for it (string keys), or nil when it does not run
      def for(product_root, name)
        Pipeline::Pack::LocalSource.active_capabilities(product_root.to_s)[name.to_s]
      end
    end
  end
end
