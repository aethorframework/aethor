# frozen_string_literal: true

require_relative "../../adapters/registry"

module Aethor
  module Pipeline
    module Rendering
      # Injects shared platform credentials into compose service environment.
      module Credentials
        # The capability adapters whose service takes the admin credentials, by Compose service name.
        SERVICES =
          Aethor::Adapters::Registry
            .services
            .select(&:credentials)
            .to_h { |service| [service.module_name.to_sym, service] }
            .freeze

        module_function

        # @param compose [Hash]
        # @param credentials [#user, #password, nil]
        # @return [Hash]
        def wire_compose(compose:, credentials:)
          return compose unless credentials

          services = compose[:services] || compose["services"]
          return compose unless services.is_a?(Hash)

          compose.merge(services: patch_services(services, credentials))
        end

        # @param services [Hash]
        # @param credentials [#user, #password]
        # @return [Hash]
        def patch_services(services, credentials)
          services.to_h do |name, service|
            [name, patch_service(name.to_sym, service, credentials)]
          end
        end
        module_function :patch_services

        # @param name [Symbol]
        # @param service [Object]
        # @param credentials [#user, #password]
        # @return [Object]
        def patch_service(name, service, credentials)
          adapter = SERVICES[name]
          return service unless adapter && service.is_a?(Hash)

          with_healthcheck(with_environment(service, adapter.credentials, credentials), adapter, credentials.user)
        end
        module_function :patch_service

        # @param service [Hash]
        # @param keys [Hash]
        # @param credentials [#user, #password]
        # @return [Hash]
        def with_environment(service, keys, credentials)
          environment = symbolize(service[:environment] || service["environment"] || {})
          environment = environment.merge(
            keys[:user].to_sym => credentials.user,
            keys[:password].to_sym => credentials.password,
          )
          symbolize(service).merge(environment: environment)
        end
        module_function :with_environment

        # @param service [Hash]
        # @param adapter [Class] the capability adapter of the service
        # @param user [String]
        # @return [Hash]
        def with_healthcheck(service, adapter, user)
          test = adapter.healthcheck_test(user)
          return service unless test

          healthcheck = symbolize(service[:healthcheck] || {})
          service.merge(healthcheck: healthcheck.merge(test:))
        end
        module_function :with_healthcheck

        # @param hash [Hash]
        # @return [Hash]
        def symbolize(hash)
          hash.transform_keys(&:to_sym)
        end
        module_function :symbolize
      end
    end
  end
end
