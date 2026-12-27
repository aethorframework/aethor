# frozen_string_literal: true

require "i18n"

require_relative "../../config/host_file"
require_relative "../../config/install_state"
require_relative "schema"
require_relative "errors"

module Aethor
  module Support
    module Locale
      # Reads and writes the UI locale the host chose: +locale+ of the host's file ({Config::HostFile}). Before the
      # host had that file it was a line in +<state dir>/locale+, still read when the file does not say, and copied
      # into the file when +aethor init+ writes it. Resolution order for {.name}: the host's choice (when available)
      # → {Schema::DEFAULT} (+en+).
      module Active
        FILE = "locale"
        KEY = "locale"

        class << self
          # @return [String] the state file of earlier releases
          def legacy_path
            File.join(::Aethor::Config::InstallState.state_dir, FILE)
          end

          # @param host_file [Config::HostFile]
          # @return [String, nil]
          def local_name(host_file: ::Aethor::Config::HostFile.default)
            host_file.value(KEY)&.to_s || legacy_name
          end

          # @param path [String] the state file of earlier releases
          # @return [String, nil] what it holds, for the host's file to take once
          def legacy_name(path: legacy_path)
            return unless File.file?(path)

            name = File.read(path).strip
            name unless name.empty?
          end

          # @param host_file [Config::HostFile]
          # @return [String]
          def name(host_file: ::Aethor::Config::HostFile.default)
            local = local_name(host_file:)
            return local if local && available_locales.include?(local)

            Schema::DEFAULT
          end

          # @param host_file [Config::HostFile]
          # @return [Boolean]
          def configured?(host_file: ::Aethor::Config::HostFile.default)
            !local_name(host_file:).to_s.empty?
          end

          # @param root [String]
          # @return [Array<String>]
          def available_locales(root: Schema::LOCALES_ROOT)
            Dir.glob(File.join(root, "**", "*.yml"))
              .map { |file| File.basename(file, ".yml") }
              .uniq
              .sort
          end

          # Persists the sole shipped locale during +aethor init+ when unset, then
          # activates {I18n.locale}.
          #
          # @param host_file [Config::HostFile]
          # @return [String] effective locale name
          def ensure_for_init!(host_file: ::Aethor::Config::HostFile.default)
            persist_sole_if_unconfigured!(host_file:)
            locale = name(host_file:)
            I18n.locale = locale.to_sym
            locale
          end

          # @param name [String]
          # @param host_file [Config::HostFile]
          # @return [String]
          # @raise [ValidationError]
          def switch!(name, host_file: ::Aethor::Config::HostFile.default)
            locale = normalize_name(name)
            ensure_available!(locale)
            host_file.write!(KEY, locale)
          end

          # Forgets the choice, in the host's file and in the state file of earlier releases.
          #
          # @param host_file [Config::HostFile]
          # @return [void]
          def clear!(host_file: ::Aethor::Config::HostFile.default)
            host_file.delete!(KEY)
            File.delete(legacy_path) if File.file?(legacy_path)
          end

          private

          # @param host_file [Config::HostFile]
          # @return [String, nil]
          def persist_sole_if_unconfigured!(host_file:)
            return if configured?(host_file:)

            locales = available_locales
            return unless locales.size == 1

            switch!(locales.first, host_file:)
          end

          # @param name [Object]
          # @return [String]
          # @raise [ValidationError]
          def normalize_name(name)
            locale = name.to_s.strip
            raise ValidationError, ["locale name is blank"] if locale.empty?

            locale
          end

          # @param name [String]
          # @return [void]
          # @raise [ValidationError]
          def ensure_available!(name)
            return if available_locales.include?(name)

            raise ValidationError, ["locale #{name} is not available"]
          end
        end
      end
    end
  end
end
