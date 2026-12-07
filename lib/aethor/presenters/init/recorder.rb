# frozen_string_literal: true

require "delegate"

module Aethor
  module Presenters
    class Init
      # Stands in for the Thor shell while a phase of `aethor init` runs: it keeps what the steps say
      # instead of printing it, so the phase can end with one line. Questions and colors go to the shell.
      class Recorder < SimpleDelegator
        # Status words of a line that the phase shows even when it went well.
        PROBLEMS = %i[warn warning error].freeze

        # One line a step said.
        Entry = Data.define(:kind, :args) do
          # @return [String, nil] the message of a +say_status+ line with a problem
          def problem
            status, message = args
            message.to_s if kind == :say_status && PROBLEMS.include?(status&.to_sym)
          end
        end

        class << self
          # Records for the shell of +context+ while the block runs, then gives the shell back.
          #
          # @param context [Interactor::Context]
          # @yieldparam recorder [Recorder]
          # @return [Object] what the block returns
          def swap(context)
            recorder = new(context.shell)
            context.shell = recorder
            yield recorder
          ensure
            context.shell = recorder.shell if recorder
          end
        end

        # @param shell [Thor::Shell]
        def initialize(shell)
          super
          @entries = []
        end

        # @return [Thor::Shell] the shell this records for
        def shell
          __getobj__
        end

        # @return [void]
        def say(*args)
          @entries << Entry.new(:say, args)
        end

        # @return [void]
        def say_status(*args)
          @entries << Entry.new(:say_status, args)
        end

        # @return [Array<String>] the warnings and errors the steps said
        def problems
          @entries.filter_map(&:problem)
        end

        # Prints what the steps said, as they said it.
        #
        # @return [void]
        def replay
          @entries.each { |entry| shell.public_send(entry.kind, *entry.args) }
        end
      end
    end
  end
end
