# frozen_string_literal: true

# A configuration kind built from plain Ruby objects, for specs of the extension seams.
module FakeConfigurationKind
  # Document built by {Contract}.
  Document = Data.define(:name) do
    def mode = :fake

    def local? = false
  end

  # Contract: a file is valid when it has a +name+ key.
  module Contract
    module_function

    def validate(raw)
      raw.is_a?(Hash) && raw[:name] ? [] : ["name is required"]
    end

    def build(raw)
      Document.new(name: raw.fetch(:name).to_s)
    end
  end

  # Resolver returning a plain value.
  module Resolver
    module_function

    def call(request)
      [:resolved, request.configuration_name]
    end
  end

  # Target for the fake kind.
  Target = Data.define(:configuration, :instance) do
    class << self
      def build(configuration:, instance: nil)
        new(configuration:, instance:)
      end
    end

    def kind = :fake

    def local_mode? = false

    def profile_segment = "_"

    def instance_segment = instance.to_s

    def label = "#{configuration}/#{instance}"
  end

  # Inventory returning a plain value.
  module Inventory
    module_function

    def build(product_root, target:)
      [:inventory, product_root, target.configuration]
    end
  end

  ATTRIBUTES = {
    name: :fake,
    directory: "extra",
    contract: Contract,
    resolver: Resolver,
    target: Target,
    inventory: Inventory,
  }.freeze

  class << self
    # @return [Hash]
    def attributes(**overrides)
      ATTRIBUTES.merge(overrides)
    end
  end
end
