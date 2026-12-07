# frozen_string_literal: true

module Aethor
  module Pipeline
    module Resolution
      # Per-module memory/cpu sizing carried on a resolved definition.
      ResourceLimits = Data.define(:memory, :cpu)
    end
  end
end
