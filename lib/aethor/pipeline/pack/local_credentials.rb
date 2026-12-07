# frozen_string_literal: true

require_relative "platform_document"

module Aethor
  module Pipeline
    module Pack
      # Local credentials from env, defaulting to well-known local values (no secrets in YAML).
      module LocalCredentials
        DEFAULT_USER = "aethor"
        DEFAULT_PASSWORD = "aethor.local"
        USER_ENV = "AETHOR_CREDENTIALS_USER"
        PASSWORD_ENV = "AETHOR_CREDENTIALS_PASSWORD"

        module_function

        # @return [Pack::PlatformDocument::Credentials]
        def call
          Pack::PlatformDocument::Credentials.new(
            user: ENV.fetch(USER_ENV, DEFAULT_USER),
            password: ENV.fetch(PASSWORD_ENV, DEFAULT_PASSWORD),
          )
        end
      end
    end
  end
end
