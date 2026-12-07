# frozen_string_literal: true

require "aethor/extensions"
require "aethor/support/i18n_boot"

# Boot entry: loads installed extensions, configures locales (package plus extension
# locale files, before Thor +desc+ strings are evaluated), then loads the CLI.
Aethor::Extensions.load!
Aethor::Support::I18nBoot.configure!

require_relative "entry"
