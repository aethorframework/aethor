# frozen_string_literal: true

module Aethor
  module Presenters
    class Init
      # `aethor init -v`: each phase prints its title, and its steps print as they go.
      class Verbose < Init
        # @param label [String]
        # @param _context [Interactor::Context]
        # @return [void]
        def phase(label, _context)
          writer.line
          writer.line(writer.accent(label))
          yield
        end
      end
    end
  end
end
