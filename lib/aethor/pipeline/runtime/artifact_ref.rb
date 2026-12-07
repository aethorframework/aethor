# frozen_string_literal: true

require "pathname"

module Aethor
  module Pipeline
    module Runtime
      # Reference to a rendered artifact on disk.
      ArtifactRef = Data.define(:kind, :path) do
        # @return [Pathname]
        def artifact_path
          Pathname.new(path)
        end
      end
    end
  end
end
