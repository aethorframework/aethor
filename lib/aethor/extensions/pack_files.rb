# frozen_string_literal: true

require_relative "errors"

module Aethor
  module Extensions
    # The names of the YAML files an extension may own in +.aethor/+ (see {Extension#pack_files}).
    module PackFiles
      NAME = /\A[a-z][a-z0-9_-]*\.yml\z/
      # Files aethor owns: the workspace, the local configuration and the retired workstation file.
      RESERVED = %w[workspace.yml local.yml workstation.yml].freeze

      module_function

      # @param names [Array<String>]
      # @return [Array<String>] the names as strings
      # @raise [Error] when a name is not a file name of +.aethor/+ or is one aethor owns
      def validate(names)
        names.map { |name| name.to_s.strip }.each { |name| verify(name) }
      end

      # @param name [String]
      # @return [void]
      # @raise [Error]
      def verify(name)
        raise Error, "pack file #{name.inspect} must match #{NAME.source}" unless NAME.match?(name)
        raise Error, "pack file #{name} is owned by aethor" if RESERVED.include?(name)
      end
    end
  end
end
