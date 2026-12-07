# frozen_string_literal: true

require "rubygems"

require_relative "../../../support/install_kind"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Builds the command that removes the program. Implode prints it and never runs it.
        #
        # Under RubyGems the command is +gem uninstall+ followed by every installed gem that
        # depends at runtime on +aethor+ (dependents first) and +aethor+ itself. Outside
        # RubyGems (a development checkout or a Bundler setup) there is no command.
        class UninstallHint
          GEM_NAME = "aethor"

          # @param specifications [#each] installed gem specifications
          # @param install_kind [#kind] see {Support::InstallKind}
          def initialize(specifications: Gem::Specification, install_kind: Support::InstallKind.new)
            @specifications = specifications
            @install_kind = install_kind
          end

          # @return [String, nil] +gem uninstall ...+, or +nil+ when aethor is not a RubyGems install
          def command
            return unless @install_kind.kind == :rubygems

            "gem uninstall #{(dependents_of(GEM_NAME) + [GEM_NAME]).join(" ")}"
          end

          # @return [Array<String>] names of installed gems depending on +name+, deepest first
          def dependents_of(name, seen = [name])
            direct = direct_dependents(name) - seen
            direct.flat_map { |dependent| dependents_of(dependent, seen + direct) + [dependent] }.uniq
          end

          private

          def direct_dependents(name)
            runtime_names = @specifications.to_h { |spec| [spec, spec.runtime_dependencies.map(&:name)] }
            runtime_names.select { |_spec, names| names.include?(name) }.keys.map(&:name).uniq.sort
          end
        end
      end
    end
  end
end
