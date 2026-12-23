# frozen_string_literal: true

require_relative "../../../../pipeline/runtime/platform_stack"

module Aethor
  module Interactors
    module Steps
      module Stack
        module Concerns
          # Shared compose lifecycle UX for stack verbs (finish / unavailable / failure copy).
          #
          # Including classes declare +ACTION+. Default +#messages+ maps
          # +:#{action}ed+ / +:failed+ through service-aware locale keys. Used by
          # {Steps::Stack::Action} (Stop Template Method) and by Up/Restart after they
          # drop Action inheritance.
          module Lifecycle
            SUCCESS_STATUSES = %i[started stopped restarted removed].freeze
            SUCCESS_FOR = { start: :started, stop: :stopped, restart: :restarted }.freeze
            SHARED_SCOPE = "interactors.concerns.compose_artifact"

            private

            def finish(spinner, result)
              spinner.conclude(
                SUCCESS_STATUSES.include?(result),
                messages.fetch(result),
                failure: :error,
              )
            end

            def messages
              status = SUCCESS_FOR.fetch(action)
              {
                status => status_message(status),
                failed: status_message(:failed),
              }
            end

            def status_message(key)
              service ? translate(:"service_#{key}", service: service) : translate(key)
            end

            def fail_unavailable
              name = Pipeline::Runtime::PlatformStack.runtime_name
              say_status(
                :error,
                I18n.t("#{SHARED_SCOPE}.required", name: name, action: action),
                :red,
              )
              say_status(:warn, I18n.t("#{SHARED_SCOPE}.doctor_hint"), :yellow)
              fail_reported(I18n.t("#{SHARED_SCOPE}.unavailable", name: name))
            end

            def failure_error
              target = service || I18n.t("#{SHARED_SCOPE}.local_stack")
              I18n.t("#{SHARED_SCOPE}.failure_error", action: action, target: target)
            end

            def service
              context.service
            end

            def action
              self.class::ACTION
            end
          end
        end
      end
    end
  end
end
