# frozen_string_literal: true

require_relative "../finding"
require_relative "../schema"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Shared helpers for doctor check implementations.
        #
        # Defines +ok+, +warning+ and +error+ finding builders. Each takes
        # +(id, message, resolution = nil, **extras)+, where +resolution+ may be a String, a
        # {NextStep}, an Array of either, or +nil+, and +extras+ are the optional fields of {Finding}
        # (+details+, +repairs+, +note+). It returns a {Finding}.
        module Base
          {
            ok: Schema::STATUS_OK,
            warning: Schema::STATUS_WARNING,
            error: Schema::STATUS_ERROR,
          }.each do |name, status|
            define_singleton_method(name) do |id, message, resolution = nil, **extras|
              Finding.new(id:, status:, message:, **FINDING_DEFAULTS, resolution:, **extras)
            end
          end
        end
      end
    end
  end
end
