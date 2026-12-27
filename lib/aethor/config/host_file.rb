# frozen_string_literal: true

require "fileutils"
require "yaml"

require_relative "../support/xdg_home"

module Aethor
  module Config
    # The host's own file, +$XDG_CONFIG_HOME/aethor/host.yml+ (+kind: Host+): the choices a person makes once for
    # this machine, outside every product's repository, read by every workspace on it. Only those choices go in it
    # ({KEYS}); state stays under +$XDG_STATE_HOME/aethor/+.
    #
    #   apiVersion: aethorframework.org/v1alpha1
    #   kind: Host
    #   package_manager: apt
    #   locale: en
    HostFile = Data.define(:path) do
      class << self
        # @return [HostFile] the host's file in aethor's configuration directory, as the environment says now
        def default
          new(path: File.join(Support::XdgHome.config_dir, HostFile::FILE))
        end
      end

      # @return [Boolean]
      def exists?
        File.file?(path)
      end

      # @return [Hash{String => Object}] the choices; empty without the file
      # @raise [Invalid] when it is not YAML, not a mapping, or not of +kind: Host+
      def load
        return {} unless exists?

        checked(YAML.safe_load_file(path)).except("apiVersion", "kind")
      rescue Psych::SyntaxError => error
        raise HostFile::Invalid, "#{path} is not YAML: #{error.message}"
      end

      # The choices, or none when the file cannot be read (+aethor doctor+ reports why).
      #
      # @return [Hash{String => Object}]
      def read
        load
      rescue HostFile::Invalid
        {}
      end

      # @param key [String]
      # @return [Object, nil]
      def value(key)
        read[key]
      end

      # Sets +key+ to +value+ and keeps the other choices.
      #
      # @param key [String]
      # @param value [Object]
      # @return [Object] +value+
      def write!(key, value)
        dump(read.merge(key => value))
        value
      end

      # @param key [String]
      # @return [void]
      def delete!(key)
        choices = read
        dump(choices.except(key)) if choices.key?(key)
      end

      # Writes the file when it is missing, with +values+ (those the state files held before the host had one).
      #
      # @param values [Hash{String => Object, nil}]
      # @return [Boolean] whether it wrote the file
      def ensure!(values = {})
        return false if exists?

        dump(values.compact)
        true
      end

      private

      def checked(document)
        raise HostFile::Invalid, "#{path} is not a mapping" unless document.is_a?(Hash)
        raise HostFile::Invalid, "#{path} is not of kind #{HostFile::KIND}" unless document["kind"] == HostFile::KIND

        document
      end

      def dump(choices)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, YAML.dump({ "apiVersion" => HostFile::API_VERSION, "kind" => HostFile::KIND }.merge(choices)))
      end
    end

    HostFile::FILE = "host.yml"
    HostFile::API_VERSION = "aethorframework.org/v1alpha1"
    HostFile::KIND = "Host"
    # The choices the file holds, each named by the adapter kind it chooses or by what it sets.
    HostFile::KEYS = %w[
      dns
      hook_manager
      ingress
      locale
      package_manager
      runtime
      runtime_manager
      static_hosting
      tls
      vcs
    ].freeze

    # Raised when the host's file is not one aethor can read. Assigned rather than opened with +class+: RDoc cannot
    # nest a class under a constant that holds a Data class, and stops the gem's install there.
    HostFile::Invalid = Class.new(StandardError)
  end
end
