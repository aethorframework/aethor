# frozen_string_literal: true

require "rbconfig"

module Aethor
  module Support
    # The host's operating system as aethor's adapters ask for it: its family (+os_key+: +macos+, +linux+ or
    # +unknown+) and, on Linux, the identifiers of its distribution from +/etc/os-release+ (+ID+ and +ID_LIKE+). Which
    # package managers serve the host and which one is its own is each adapter's answer (+os_keys+, +native?+).
    module HostOs
      OS_RELEASE_PATH = "/etc/os-release"
      FAMILIES = {
        /darwin/ => :macos,
        /linux/ => :linux,
      }.freeze

      module_function

      # @param host_os [String] Ruby's +host_os+
      # @return [Symbol] +:macos+, +:linux+ or +:unknown+
      def os_key(host_os: RbConfig::CONFIG.fetch("host_os", ""))
        FAMILIES.find { |pattern, _key| host_os.match?(pattern) }&.last || :unknown
      end

      # @param path [String]
      # @return [Array<String>] the distribution's +ID+ and its +ID_LIKE+ identifiers, lower case; empty without the
      #   file
      def release_ids(path: OS_RELEASE_PATH)
        release = parse_os_release(path)
        [release.fetch("ID", ""), *release.fetch("ID_LIKE", "").split]
          .map(&:downcase)
          .reject(&:empty?)
      end

      # @param path [String]
      # @return [Hash{String => String}]
      def parse_os_release(path)
        return {} unless File.file?(path)

        File.readlines(path, chomp: true).each_with_object({}) do |line, values|
          next if line.start_with?("#") || !line.include?("=")

          key, value = line.split("=", 2)
          values[key] = value.delete_prefix('"').delete_suffix('"')
        end
      end
    end
  end
end
