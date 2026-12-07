# frozen_string_literal: true

require_relative "../context"

module Aethor
  module Workspace
    module Apps
      module InitSteps
        # Single init step for a detected project type (runtime, bundler, hooks, …).
        #
        # Subclasses implement {.id}, optionally {.applicable?}, and {.call}.
        class InitStep
          class << self
            # @return [Symbol]
            def id
              raise(NotImplementedError, "#{name} must implement .id")
            end

            # @param _path [String]
            # @param _repo [Object, nil]
            # @return [Boolean]
            # Accept +repo:+ (and future kwargs). Do not name the kwarg +_repo:+ —
            # Ruby does not alias underscored keyword names to their bare form.
            def applicable?(_path, **)
              true
            end

            # @param _context [Aethor::Workspace::Apps::Context]
            # @return [Symbol] +:ok+, +:skipped+, +:failed+, or +:unavailable+
            def call(_context)
              raise(NotImplementedError, "#{name} must implement .call")
            end
          end
        end
      end
    end
  end
end
