# frozen_string_literal: true

require "pathname"

module Aethor
  module Pipeline
    module Rendering
      # A rendered platform artifact produced by a renderer.
      Artifact = Data.define(:renderer_id, :path, :content) do
        # @param path [String, Pathname]
        # @return [Pathname]
        def output_path
          Pathname.new(path)
        end
      end
    end
  end
end
