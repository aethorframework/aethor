# frozen_string_literal: true

require_relative "../pack/paths"

module Aethor
  module Pipeline
    module Reconcile
      # Three-segment apply/pins filesystem layout: +configuration / profile segment / instance segment+.
      #
      # Targets provide +configuration+, +profile_segment+ and +instance+. A target without an
      # instance uses {Pack::Schema::NIL_INSTANCE_SEGMENT}.
      module StatePathLayout
        module_function

        # @param target [#configuration, #profile_segment, #instance]
        # @return [Array<String>]
        def segments_for(target)
          Pack::Paths.apply_path_segments(
            configuration: target.configuration,
            profile: target.profile_segment,
            instance: target.instance,
          )
        end

        # Value written under the checkpoint YAML +profile+ key.
        #
        # @param target [#profile_segment]
        # @return [String]
        def checkpoint_profile_field(target) = target.profile_segment
      end
    end
  end
end
