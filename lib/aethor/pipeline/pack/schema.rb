# frozen_string_literal: true

require_relative "../capability_registry"

module Aethor
  module Pipeline
    module Pack
      # Constants for the product-root `.aethor/` workspace pack contract.
      module Schema
        # Pack identity and top-level files.
        module Layout
          API_VERSION = "aethorframework.org/v1alpha1"
          PACK_DIR_NAME = ".aethor"
          STATE_DIR_NAME = "state"
          WORKSPACE_FILE = "workspace.yml"
          # Retired pack entries, with the error key that says where their content goes. A pack that still
          # has one fails to load, so what it holds is not silently ignored. +workstation.yml+ is the +host:+
          # section of +local.yml+; +configurations/+ held +local.yml+ and the directories of extension kinds,
          # which now sit in +.aethor/+.
          RETIRED_ENTRIES = {
            "workstation.yml" => :retired_workstation,
            "configurations" => :retired_configurations,
          }.freeze
        end

        # Lock and render locations at the product root.
        module Directories
          LOCK_FILE = "aethor.lock"
          RENDER_DIR_NAME = "render"
        end

        # Pack configuration names: +.aethor/local.yml+ and the files of extension kinds.
        module Configurations
          # Required configuration basename (+.aethor/local.yml+).
          LOCAL_CONFIGURATION = "local"
          # Its file, next to +workspace.yml+.
          LOCAL_FILE = "local.yml"
          # Mode of the document built from +local.yml+.
          MODE_LOCAL = :local
          REQUIRED_CONFIGURATION_NAMES = [LOCAL_CONFIGURATION].freeze
        end

        # Configuration and service name rules and instance path fillers.
        module Naming
          # Safe Configuration YAML basename (no path segments).
          CONFIGURATION_NAME_PATTERN = /\A[a-z][a-z0-9_-]*\z/
          # Instance path filler for targets without an instance.
          NIL_INSTANCE_SEGMENT = "_"
        end

        # Profile selection names.
        module Profiles
          DEFAULT_PROFILE_NAME = "default"
          FORBIDDEN_DEFAULT_PROFILE_KEY = "default_profile"
          ACTIVE_PROFILE_FILE = "profile"
        end

        # Apply and pins state file names.
        module StateFiles
          APPLY_STATE_DIR = "apply"
          APPLY_CHECKPOINT_FILE = "checkpoint.yml"
          PINS_STATE_DIR = "pins"
          PINS_FILE = "pins.yml"
          PINS_APPLIED_FILE = "applied.yml"
        end

        # Document kinds and binding vocabulary.
        module Kinds
          CONFIGURATION_KIND = "Configuration"

          RESERVED_BINDING_KEYS = %i[module provider version].freeze
          PLACEHOLDER_TOKEN = "TODO"
        end

        # Service lifecycle values.
        module Lifecycle
          LIFECYCLE_EPHEMERAL = "ephemeral"
          LIFECYCLE_PERSISTENT = "persistent"
          LIFECYCLES = [LIFECYCLE_EPHEMERAL, LIFECYCLE_PERSISTENT].freeze
        end

        # Destroy expectations.
        module Destroy
          DESTROY_EXPECTED = "expected"
          DESTROY_EXCEPTIONAL = "exceptional"
          DESTROY_EXPECTATIONS = [DESTROY_EXPECTED, DESTROY_EXCEPTIONAL].freeze
        end

        # Capability vocabulary derived from the capability registry.
        module Capabilities
          SIMPLE_CAPABILITIES = (
            ::Aethor::Pipeline::CapabilityRegistry::SIMPLE_CAPABILITIES + %i[identity]
          ).freeze

          OBSERVABILITY_FACETS = ::Aethor::Pipeline::CapabilityRegistry::OBSERVABILITY_FACETS

          RUNTIMES = ::Aethor::Pipeline::CapabilityRegistry::RUNTIMES
        end

        include Layout
        include Directories
        include Configurations
        include Naming
        include Profiles
        include StateFiles
        include Kinds
        include Lifecycle
        include Destroy
        include Capabilities

        module_function

        # @param value [Object]
        # @return [Boolean]
        def placeholder?(value)
          value.to_s == PLACEHOLDER_TOKEN
        end

        # @param name [String] configuration basename
        # @return [Boolean] safe identifier that does not shadow +local+
        def extension_name?(name)
          name != LOCAL_CONFIGURATION && name.match?(CONFIGURATION_NAME_PATTERN)
        end
      end
    end
  end
end
