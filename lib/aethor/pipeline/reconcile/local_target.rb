# frozen_string_literal: true

require_relative "../pack/schema"
require_relative "errors"

module Aethor
  module Pipeline
    module Reconcile
      # Local reconcile target: profile only (configuration is always +local+; no instance).
      LocalTarget = Data.define(:profile) do
        class << self
          # @param profile [String, Symbol]
          # @return [LocalTarget]
          # @raise [ValidationError]
          def build(profile:)
            name = profile.to_s.strip
            raise ValidationError, ["profile must be present"] if name.empty?

            new(profile: name)
          end
        end

        # @return [String]
        def configuration = Pack::Schema::LOCAL_CONFIGURATION

        # @return [nil]
        def instance = nil

        # Path segment for state trees.
        #
        # @return [String]
        def instance_segment = Pack::Schema::NIL_INSTANCE_SEGMENT

        # @return [String] the profile
        def profile_segment = profile

        # @return [Symbol]
        def kind = Pack::Schema::MODE_LOCAL

        # @return [Boolean]
        def local_mode? = true

        # Operator-facing label (+local/<profile>+).
        #
        # @return [String]
        def label = "#{configuration}/#{profile}"
      end
    end
  end
end
