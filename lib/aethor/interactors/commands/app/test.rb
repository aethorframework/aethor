# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../support/process_runner"

module Aethor
  module Interactors
    module Commands
      module App
        # Runs the checkout's in-container RSpec helper (`container_rspec.sh`) with
        # live I/O. Forwards argv to `bundle exec rspec` inside the Compose service.
        class Test < ::Aethor::Interactors::Base
          SCOPE = "interactors.commands.app.test"
          HELPER = "script/helpers/container_rspec.sh"

          def call
            return fail_missing_helper unless helper_present?
            return if Support::ProcessRunner.stream("bash", HELPER, *rspec_args, chdir: checkout_path)

            fail_rspec
          end

          private

          def checkout_path
            context.checkout_path
          end

          def service
            context.service
          end

          def rspec_args
            Array(context.rspec_args)
          end

          def helper_path
            File.join(checkout_path, HELPER)
          end

          def helper_present?
            File.file?(helper_path)
          end

          def fail_missing_helper
            say_status(:error, translate(:missing_helper, service: service), :red)
            say_status(:warn, translate(:missing_helper_resolution), :yellow)
            fail_reported(translate(:fail_missing_helper, service: service))
          end

          def fail_rspec
            say_status(:error, translate(:failed, service: service), :red)
            fail_reported(translate(:fail_error, service: service))
          end
        end
      end
    end
  end
end
