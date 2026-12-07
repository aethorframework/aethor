# frozen_string_literal: true

require_relative "../../base"
require_relative "../../../presenters/local/profile_catalog"
require_relative "../../../pipeline/pack/errors"

module Aethor
  module Interactors
    module Steps
      module Profile
        # Lists local pack profiles as flat status lines; marks the active one.
        class List < ::Aethor::Interactors::Base
          SCOPE = "interactors.steps.profile.list"

          def call
            render(Presenters::Local::ProfileCatalog.labels)
          rescue Pipeline::Pack::ValidationError => error
            fail_pack(error)
          end

          private

          def render(labels)
            return announce_empty if labels.empty?

            labels.each { |label| say_status(:ok, label, :green) }
          end

          def announce_empty
            say_status(:warn, translate(:empty), :yellow)
          end

          def fail_pack(error)
            say_status(:error, error.message, :red)
            # No +error:+ — {Cli::Concerns::Execution} would raise Thor::Error and reprint.
            context.fail!
          end
        end
      end
    end
  end
end
