# frozen_string_literal: true

require "rbconfig"

require_relative "../config/package_manager"
require_relative "host_os/catalog"

module Aethor
  module Support
    # Detects the host OS family and suggests a package-manager adapter name.
    #
    # Classification is driven by +config/host_os/*.yml+: each file is a family
    # (+os_key+, package managers, default PM, optional +distro_keys+). Adapter
    # +os_keys+ still filter YAML candidates.
    class HostOs
      OS_RELEASE_PATH = "/etc/os-release"

      # Snapshot of host-OS classification for package-manager and toolchain selection.
      Detection = Data.define(:family, :os_key, :distro, :suggested_package_manager, :package_managers)

      class << self
        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [Detection]
        def detect(host_os: default_host_os, os_release_path: OS_RELEASE_PATH, catalog_root: Catalog::ROOT)
          detection_from_match(
            Catalog.match(
              host_os: host_os,
              tokens: release_tokens(parse_os_release(os_release_path)),
              root: catalog_root,
            ),
          )
        end

        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [Symbol]
        def family(**kwargs) = detect(**kwargs).family

        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [Symbol]
        def os_key(**kwargs) = detect(**kwargs).os_key

        # Matched +distro_keys+ token (+ubuntu+, +arch+, …), when any.
        #
        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [Symbol, nil]
        def distro(**kwargs) = detect(**kwargs).distro

        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [String, nil]
        def suggested_package_manager(**kwargs) = detect(**kwargs).suggested_package_manager

        # Family-configured managers, filtered to adapters compatible with +os_key+.
        #
        # @param host_os [String]
        # @param os_release_path [String]
        # @param catalog_root [String]
        # @return [Array<String>]
        def package_managers(**kwargs) = detect(**kwargs).package_managers

        private

        def detection_from_match(match)
          profile = match.profile
          os_key = profile.os_key
          managers = compatible_managers(profile.package_managers, os_key)

          Detection.new(
            family: profile.name,
            os_key: os_key,
            distro: match.distro_key,
            suggested_package_manager: resolve_suggestion(profile.default_package_manager, managers),
            package_managers: managers,
          )
        end

        def default_host_os
          RbConfig::CONFIG.fetch("host_os", "")
        end

        def compatible_managers(names, os_key)
          compatible = Config::PackageManager.names_for(os_key: os_key)
          names.select { |name| compatible.include?(name) }
        end

        def resolve_suggestion(default, managers)
          return default if default && managers.include?(default)

          managers.first
        end

        def release_tokens(os_release)
          id = os_release.fetch("ID", "").downcase
          like = os_release.fetch("ID_LIKE", "").downcase.split
          [id, *like].reject(&:empty?)
        end

        def parse_os_release(path)
          return {} unless File.file?(path)

          File.readlines(path, chomp: true).each_with_object({}) do |line, values|
            assign_release_line(values, line)
          end
        end

        def assign_release_line(values, line)
          return if line.empty? || line.start_with?("#")

          key, value = line.split("=", 2)
          return unless key && value

          values[key] = value.delete_prefix('"').delete_suffix('"')
        end
      end
    end
  end
end
