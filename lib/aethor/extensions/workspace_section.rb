# frozen_string_literal: true

require_relative "errors"

module Aethor
  module Extensions
    # A top-level section of +.aethor/workspace.yml+ that an extension owns (see {Extension#workspace_section}).
    # aethor validates the rest of the file and hands the section to the extension's contract; it never reads
    # what the section says. Without the extension, the section is an unknown key of the file.
    #
    # +contract+ answers +errors(value)+ with the problems of the section, each a message without the section
    # name (aethor puts +<name>.+ before it), or an empty array.
    class WorkspaceSection < Data.define(:name, :contract)
      NAME = /\A[a-z][a-z_]*\z/
      # The keys aethor owns in +workspace.yml+.
      RESERVED = %w[
        apiVersion
        kind
        metadata
        services
        network
        policy
        capabilities
      ].freeze

      # @param name [Symbol, String] the key of the section (+[a-z][a-z_]*+)
      # @param contract [#errors]
      # @raise [Error] when the name is not a key, is one aethor owns, or the contract does not answer +errors+
      def initialize(name:, contract:)
        key = name.to_s
        raise Error, "workspace section #{key} is owned by aethor" if RESERVED.include?(key)
        raise Error, "workspace section #{key.inspect} must match #{NAME.source}" unless NAME.match?(key)

        super(name: key.to_sym, contract: WorkspaceSection.answering("workspace section #{key}", contract))
      end

      class << self
        # @param label [String] what the contract is of, for the message
        # @param contract [Object]
        # @return [#errors] the contract
        # @raise [Error] when it does not answer +errors+
        def answering(label, contract)
          contract.public_method(:errors)
          contract
        rescue NameError
          raise Error, "#{label} contract must respond to errors"
        end
      end

      # @param value [Object] what the file says under the section
      # @return [Array<String>] its problems, as +<name>.<message>+
      def errors(value)
        Array(contract.errors(value)).map { |message| "#{name}.#{message}" }
      end
    end
  end
end
