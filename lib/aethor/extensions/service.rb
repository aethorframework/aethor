# frozen_string_literal: true

module Aethor
  module Extensions
    # One service of a workspace, as an extension reads it: who it is, where its checkout is and which API
    # versions it has. Built by {Services.for}.
    #
    # +api_versions+ lists the versions the manifest declares, or the ones found in the checkout when it
    # declares none. A version the manifest declares whose document is not in the checkout is listed with a
    # nil +document+.
    class Service < Data.define(
      :name,
      :display_name,
      :description,
      :path,
      :present,
      :api_versions,
      :valid,
      :errors,
    )
      # One API version of a service: its name (+v1+) and the absolute path of its OpenAPI document, or nil
      # when the checkout does not have it.
      ApiVersion = Data.define(:name, :document)

      # @return [Boolean] whether the checkout exists
      def present?
        present
      end

      # @return [Boolean] whether the service's +aethor.yml+ has no errors (a service without one is valid)
      def valid?
        valid
      end
    end
  end
end
