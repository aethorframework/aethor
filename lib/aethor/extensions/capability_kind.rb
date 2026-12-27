# frozen_string_literal: true

require_relative "errors"
require_relative "workspace_section"

module Aethor
  module Extensions
    # A kind of capability an extension adds under +capabilities:+ of +.aethor/workspace.yml+ (see
    # {Extension#capability_kind}). aethor accepts the key, hands its value to the extension's contract, lets a
    # variant change it or turn it off with +false+ as it does any capability, and gives the extension what the
    # selected profile resolves ({Aethor::Extensions.capability}). It binds no module: the extension runs it
    # through what aethor already has (a static site, a target). Without the extension, the key is a capability
    # aethor does not know.
    #
    # +contract+ answers +errors(value)+ with the problems of the value, each a message without the path (aethor
    # puts +capabilities.<name>.+ before it), or an empty array.
    class CapabilityKind < Data.define(:name, :contract)
      NAME = /\A[a-z][a-z_]*\z/

      # @param name [Symbol, String] the key under +capabilities:+ (+[a-z][a-z_]*+)
      # @param contract [#errors]
      # @raise [Error] when the name is not a key, is a capability aethor has, or the contract does not answer
      #   +errors+
      def initialize(name:, contract:)
        key = name.to_s
        symbol = key.to_sym
        raise Error, "capability #{key} is aethor's" if CapabilityKind.aethors.include?(symbol)
        raise Error, "capability #{key.inspect} must match #{NAME.source}" unless NAME.match?(key)

        super(name: symbol, contract: WorkspaceSection.answering("capability #{key}", contract))
      end

      class << self
        # @return [Array<Symbol>] the capabilities aethor has (loaded when an extension registers one: the
        #   registry of capabilities reads the adapters, which load after the extension API)
        def aethors
          require_relative "../pipeline/capability_registry"
          Pipeline::CapabilityRegistry::CAPABILITIES
        end
      end

      # @param value [Object] what +capabilities.<name>+ says
      # @return [Array<String>] its problems, as +capabilities.<name>.<message>+
      def errors(value)
        Array(contract.errors(value)).map { |message| "capabilities.#{name}.#{message}" }
      end
    end
  end
end
