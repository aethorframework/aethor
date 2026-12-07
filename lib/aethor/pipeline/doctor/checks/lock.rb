# frozen_string_literal: true

require_relative "../../lock/engine"
require_relative "../../lock/errors"
require_relative "../../lock/parser"
require_relative "../../lock/schema"
require_relative "../schema"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Validates product-root aethor.lock against the resolved platform.
        class Lock
          SCOPE = "pipeline.doctor.checks.lock"

          class << self
            # @return [Symbol]
            def id
              :lock
            end

            # @return [Symbol]
            def section = :machine

            # @return [Finding]
            def call
              return missing_lock_finding unless lock_file?

              verify_lock
            rescue ::Aethor::Pipeline::Lock::ValidationError, ::Aethor::Pipeline::Lock::DriftError => error
              lock_error(error)
            end

            private

            def lock_file?
              File.file?(::Aethor::Pipeline::Lock::Schema.path)
            end

            def missing_lock_finding
              Base.warning(id, I18n.t("#{SCOPE}.missing"), repairs: [:write_lock])
            end

            def verify_lock
              lock = ::Aethor::Pipeline::Lock::Parser.load
              ::Aethor::Pipeline::Lock::Engine.verify(lock:)
              Base.ok(id, I18n.t("#{SCOPE}.ok"), note: I18n.t("#{SCOPE}.note"))
            end

            # @param error [StandardError]
            # @return [String]
            # A lock that no longer matches the platform is rewritten by the fix; a broken one is the user's.
            def lock_error(error)
              message = error.message
              if error.is_a?(::Aethor::Pipeline::Lock::DriftError)
                return Base.error(id, message, repairs: [:write_lock])
              end

              Base.error(id, message, I18n.t("#{SCOPE}.repair_resolution"))
            end
          end
        end
      end
    end
  end
end
