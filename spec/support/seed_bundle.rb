# frozen_string_literal: true

# Minimal loaded workspace pack for seed specs: only the workspace name is read.
SeedBundle = Struct.new(:workspace) do
  class << self
    # @param name [String]
    # @return [SeedBundle]
    def named(name)
      new(Struct.new(:metadata).new(Struct.new(:name).new(name)))
    end
  end
end
