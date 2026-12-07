# frozen_string_literal: true

require_relative "../../base"
require_relative "../../steps/profile/list"
require_relative "../../steps/profile/switch"

module Aethor
  module Interactors
    module Commands
      module Local
        # Lists the local pack profiles, or switches the active one (`aethor profile [NAME]`).
        class Profile < Base
          def call
            return Steps::Profile::List.call!(context) if context.profile.to_s.strip.empty?

            Steps::Profile::Switch.call!(context)
          end
        end
      end
    end
  end
end
