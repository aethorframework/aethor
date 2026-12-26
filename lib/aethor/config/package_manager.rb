# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "../support/host_os"
require_relative "install_state"

module Aethor
  module Config
    # Resolves the package manager from `/.aethor/package_manager` and delegates to its adapter.
    #
    # Public methods on this facade (other than {.name} / {.adapter}) define the
    # adapter contract, which {Adapters::Registry} checks.
    module PackageManager
      DEFAULT_ADAPTER = InstallState::DEFAULT_PACKAGE_MANAGER

      class << self
        # @return [String] configured package manager id
        def name
          InstallState.package_manager
        end

        # @return [Array<String>] ids of the package managers in {Adapters::Registry}
        def known_names
          Adapters::Registry.ids(:package_managers).sort
        end

        # Adapter names whose {.os_keys} include +os_key+.
        #
        # @param os_key [Symbol]
        # @return [Array<String>]
        def names_for(os_key:)
          known_names.select { |stem| load_adapter_stem(stem).os_keys.include?(os_key) }
        end

        # The package managers a person may choose on this host: the adapters that serve its OS.
        #
        # @param os_key [Symbol]
        # @return [Array<String>]
        def choices(os_key: Support::HostOs.os_key)
          names_for(os_key:)
        end

        # The package manager to suggest: the first native one of the choices that is available, else the default
        # adapter when it is a choice, else the first choice.
        #
        # @param os_key [Symbol]
        # @return [String, nil] nil when no adapter serves the OS
        def suggestion(os_key: Support::HostOs.os_key)
          names = choices(os_key:)
          native = names.find { |stem| native_and_available?(load_adapter_stem(stem)) }
          native || (names.include?(DEFAULT_ADAPTER) ? DEFAULT_ADAPTER : names.first)
        end

        # @return [Class] the package manager adapter
        def adapter
          load_adapter_stem(name)
        end

        # @return [Boolean]
        def available?
          adapter.available?
        end

        # @param formula [String]
        # @return [Boolean]
        def install(formula) = adapter.install(formula)

        # @param formula [String] cask reference (adapters that have casks)
        # @return [Boolean]
        def install_cask(formula) = adapter.install_cask(formula)

        # Multi-package install when the adapter implements {.install_all} (the batch adapters).
        # One-by-one adapters fall back to sequential {.install}.
        #
        # @param formulas [Array<String>]
        # @return [Boolean]
        def install_all(formulas)
          packages = Array(formulas).map(&:to_s).reject(&:empty?)
          return true if packages.empty?
          return adapter.install_all(packages) if supports_batch_install?

          packages.all? { |formula| install(formula) }
        end

        # @return [Boolean]
        def supports_batch_install?
          adapter.supports_batch_install?
        end

        # @param formula [String]
        # @return [Boolean]
        def uninstall(formula) = adapter.uninstall(formula)

        # @param formula [String] cask reference (adapters that have casks)
        # @return [Boolean]
        def uninstall_cask(formula) = adapter.uninstall_cask(formula)

        # @param formula [String]
        # @return [Boolean] whether the package manager manages this formula
        def installed?(formula)
          adapter.installed?(formula)
        end

        # @return [Array<String>]
        def list
          adapter.list
        end

        # @return [Boolean]
        def update
          adapter.update
        end

        # @param formula [String]
        # @return [Boolean]
        def upgrade(formula) = adapter.upgrade(formula)

        # @param formula [String] cask reference (adapters that have casks)
        # @return [Boolean]
        def upgrade_cask(formula) = adapter.upgrade_cask(formula)

        # @param formula [String]
        # @return [String, nil]
        def version(formula)
          adapter.version(formula)
        end

        private

        def native_and_available?(adapter)
          adapter.native? && adapter.available?
        end

        def load_adapter_stem(manager_name)
          Adapters::Registry.find(:package_managers, manager_name) ||
            raise(KeyError, "Package manager adapter not found: #{manager_name}")
        end
      end
    end
  end
end
