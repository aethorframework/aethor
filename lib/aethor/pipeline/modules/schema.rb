# frozen_string_literal: true

require_relative "../capability_registry"

module Aethor
  module Pipeline
    module Modules
      # Constants defining the module manifest contract.
      module Schema
        API_VERSION = "aethorframework.org/v1alpha1"
        KIND = "Module"
        MODULES_ROOT = File.expand_path("../../../../modules", __dir__)
        MANIFEST_FILENAME = "module.yml"

        PROVIDES_TOKENS = Pipeline::CapabilityRegistry::PROVIDES_TOKENS
      end
    end
  end
end
