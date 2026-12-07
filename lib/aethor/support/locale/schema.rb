# frozen_string_literal: true

module Aethor
  module Support
    module Locale
      # Constants for shipped locale YAML and the default locale name.
      module Schema
        LOCALES_ROOT = File.expand_path("../../../../config/locales", __dir__)
        DEFAULT = "en"
      end
    end
  end
end
