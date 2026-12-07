# frozen_string_literal: true

require "i18n"
require "i18n/backend/fallbacks"

require_relative "../extensions"
require_relative "locale/active"
require_relative "locale/schema"

module Aethor
  module Support
    # Configures the official +i18n+ gem before CLI classes load (Thor +desc+).
    module I18nBoot
      class << self
        # Loads the package locales plus the globs registered by extensions.
        #
        # @return [void]
        def configure!
          enable_fallbacks
          append_locale_files
          apply_locale_settings
          I18n.reload!
        end

        # @return [Boolean]
        def configured?
          files = locale_files
          files.any? && (files - I18n.load_path).empty?
        end

        private

        def enable_fallbacks
          return if I18n::Backend::Simple <= I18n::Backend::Fallbacks

          I18n::Backend::Simple.include(I18n::Backend::Fallbacks)
        end

        def append_locale_files
          path = I18n.load_path
          path.concat(locale_files - path)
        end

        def apply_locale_settings
          default = Support::Locale::Schema::DEFAULT.to_sym
          I18n.available_locales = available_locale_symbols
          I18n.default_locale = default
          I18n.fallbacks = [default]
          I18n.locale = Support::Locale::Active.name.to_sym
        end

        def locale_files
          (package_locale_files + extension_locale_files).uniq
        end

        def package_locale_files
          Dir.glob(File.join(Support::Locale::Schema::LOCALES_ROOT, "**", "*.yml"))
        end

        def extension_locale_files
          Extensions.locale_globs.flat_map { |pattern| Dir.glob(pattern) }
        end

        def available_locale_symbols
          symbols = Support::Locale::Active.available_locales.map(&:to_sym)
          symbols.empty? ? [Support::Locale::Schema::DEFAULT.to_sym] : symbols
        end
      end
    end
  end
end
