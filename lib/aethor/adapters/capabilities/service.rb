# frozen_string_literal: true

module Aethor
  module Adapters
    module Capabilities
      # What every capability adapter knows about the catalog module that runs its tool.
      #
      # A capability adapter stands for one module of `modules/` (PostgreSQL for +database+, Traefik for
      # +ingress+...). The pipeline asks it for the module name and the facts of that tool instead of
      # naming the tool. Subclasses override what applies to them; the defaults say "nothing".
      class Service
        class << self
          # @return [String] the catalog module, which is also its Compose service
          def module_name
            raise NotImplementedError, "#{name} must name its module"
          end

          # @return [String] how people write the name of the tool
          def display_name
            module_name.capitalize
          end

          # @return [Integer, nil] the port the service listens on inside the stack
          def port
            nil
          end

          # @return [Boolean] whether the ingress gives the service a host of its own
          def routed?
            false
          end

          # @return [String] the first label of its host (+<subdomain>.<domain>+), when it is routed
          def subdomain
            module_name
          end

          # @return [Hash{Symbol => String}, nil] the environment keys of its admin user (+:user+,
          #   +:password+), when the stack sets one
          def credentials
            nil
          end

          # @param _user [String] the admin user
          # @return [Array<String>, nil] a Compose healthcheck test that needs the admin user
          def healthcheck_test(_user)
            nil
          end
        end
      end
    end
  end
end
