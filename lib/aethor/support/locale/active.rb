# frozen_string_literal: true

require "fileutils"
require "i18n"

require_relative "../../config/install_state"
require_relative "schema"
require_relative "errors"

module Aethor
  module Support
    module Locale
      # Reads and writes the locally selected UI locale name.
      #
      # Persisted at +<state dir>/locale+ ({Config::InstallState.state_dir}). Resolution
      # order for {.name}: local file (when available) → {Schema::DEFAULT} (+en+).
      module Active
        FILE = "locale"

        class << self
          # @return [String]
          def path
            File.join(::Aethor::Config::InstallState.state_dir, FILE)
          end

          # @param path [String]
          # @return [String, nil]
          def local_name(path: self.path)
            return unless File.file?(path)

            name = File.read(path).strip
            name unless name.empty?
          end

          # @param path [String]
          # @return [String]
          def name(path: self.path)
            local = local_name(path:)
            return local if local && available_locales.include?(local)

            Schema::DEFAULT
          end

          # @param path [String]
          # @return [Boolean]
          def configured?(path: self.path)
            !local_name(path:).to_s.empty?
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
          # @param path [String]
          # @return [String] effective locale name
          def ensure_for_init!(path: self.path)
            persist_sole_if_unconfigured!(path:)
            locale = name(path:)
            I18n.locale = locale.to_sym
            locale
          end

          # @param name [String]
          # @param path [String]
          # @return [String]
          # @raise [ValidationError]
          def switch!(name, path: self.path)
            locale = normalize_name(name)
            ensure_available!(locale)

            FileUtils.mkdir_p(File.dirname(path))
            File.write(path, "#{locale}\n")
            locale
          end

          # @param path [String]
          # @return [void]
          def clear!(path: self.path)
            File.delete(path) if File.file?(path)
          end

          private

          # @param path [String]
          # @return [String, nil]
          def persist_sole_if_unconfigured!(path:)
            return if configured?(path:)

            locales = available_locales
            return unless locales.size == 1

            switch!(locales.first, path:)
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
