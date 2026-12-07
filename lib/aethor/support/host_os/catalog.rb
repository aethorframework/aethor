# frozen_string_literal: true

require "yaml"

module Aethor
  module Support
    class HostOs
      # Loads host-OS family profiles from +config/host_os/*.yml+.
      #
      # Each document is a family (+macos+, +debian+, …) owning +os_key+,
      # package managers, default PM, and optional +distro_keys+ matched against
      # +/etc/os-release+ +ID+ / +ID_LIKE+.
      class Catalog
        ROOT = File.expand_path("../../../../config/host_os", __dir__)

        # Family profile document.
        Profile = Data.define(:name, :os_key, :package_managers, :default_package_manager, :distro_keys)

        # Matched profile plus the os-release token that selected it (when any).
        Match = Data.define(:profile, :distro_key)

        class << self
          # @param root [String]
          # @return [Hash{Symbol => Profile}]
          def profiles(root: ROOT)
            load_profiles(root)
          end

          # @param name [Symbol, String]
          # @param root [String]
          # @return [Profile]
          def profile(name, root: ROOT)
            profiles(root:).fetch(name.to_sym)
          end

          # Darwin → +macos+. Linux → first profile whose +distro_keys+ hit an
          # os-release token (ID then ID_LIKE), else +linux_other+. Otherwise
          # +unknown+.
          #
          # @param host_os [String]
          # @param tokens [Array<String>]
          # @param root [String]
          # @return [Match]
          def match(host_os:, tokens:, root: ROOT)
            return match_for(:macos, root: root) if host_os.match?(/darwin/i)
            return match_for(:unknown, root: root) unless host_os.match?(/linux/i)

            match_linux(tokens, root: root) || match_for(:linux_other, root: root)
          end

          private

          def match_for(name, root:, distro_key: nil)
            Match.new(profile: profile(name, root: root), distro_key: distro_key)
          end

          def match_linux(tokens, root:)
            tokens.each do |token|
              found = find_by_distro_key(token, root: root)
              return found if found
            end
            nil
          end

          def find_by_distro_key(token, root:)
            profiles(root:).each_value do |profile|
              next unless profile.distro_keys.include?(token)

              return Match.new(profile: profile, distro_key: token.to_sym)
            end
            nil
          end

          def load_profiles(root)
            Dir[File.join(root, "*.yml")].sort.to_h do |path|
              name = File.basename(path, ".yml").to_sym
              raw = load_yaml_hash(path)
              default = raw[:default_package_manager]
              [
                name,
                Profile.new(
                  name: name,
                  os_key: raw.fetch(:os_key).to_sym,
                  package_managers: string_list(raw[:package_managers]),
                  default_package_manager: default&.to_s,
                  distro_keys: string_list(raw[:distro_keys]),
                ),
              ]
            end
          end

          def load_yaml_hash(path)
            raw = YAML.safe_load_file(path, symbolize_names: true) || {}
            raise(ArgumentError, "host OS document must be a Hash: #{path}") unless raw.is_a?(Hash)

            raw
          end

          def string_list(value)
            Array(value).map { |entry| entry.to_s.downcase }
          end
        end
      end
    end
  end
end
