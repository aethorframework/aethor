# frozen_string_literal: true

module Aethor
  module Pipeline
    module Doctor
      # Constants for platform diagnostic results.
      module Schema
        STATUS_OK = :ok
        STATUS_WARNING = :warning
        STATUS_ERROR = :error

        STATUSES = [
          STATUS_OK,
          STATUS_WARNING,
          STATUS_ERROR,
        ].freeze
      end
    end
  end
end
