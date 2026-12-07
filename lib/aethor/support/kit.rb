# frozen_string_literal: true

require "i18n"
require "aethor_kit"
require "aethor_kit/thor"
require_relative "../version"

module Aethor
  module Support
    # Gives the shared terminal kit ({AethorKit}) what is Aethor's: the version of the logo, and the words
    # it prints, which come from +config/locales/support/kit/+.
    module Kit
      SCOPE = "support.kit"

      class << self
        # @return [void]
        def configure!
          AethorKit.configure do |settings|
            settings.program_version = Aethor::VERSION
            settings.translator = method(:translate)
          end
        end

        # @param key [String] a key of {AethorKit::Text}
        # @param values [Hash] what the text interpolates
        # @return [String, nil] the translation, nil when the locale has none
        def translate(key, **values)
          full = "#{SCOPE}.#{key}"
          I18n.t(full, **values) if I18n.exists?(full, :en)
        end
      end
    end
  end
end

Aethor::Support::Kit.configure!
