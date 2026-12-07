# frozen_string_literal: true

require_relative "next_step"
require_relative "../runtime/platform_stack"
require_relative "../../workspace/repositories/repository_catalog"

module Aethor
  module Pipeline
    module Doctor
      # What to do when the doctor finds no problem, from where the workspace stands: add its first
      # service, clone the services, start them, or look at what runs. +aethor help+ closes the list.
      module FirstSteps
        SCOPE = "pipeline.doctor.first_steps"

        module_function

        # @return [Array<NextStep>]
        def call
          [step(stage), step(:help)]
        end

        # @return [Symbol] +:add+, +:init+, +:up+ or +:status+
        def stage
          services = Workspace::Repositories::RepositoryCatalog.entries
          return :add if services.empty?
          return :init unless services.any?(&:present?)

          Runtime::PlatformStack.running? ? :status : :up
        end

        # @param key [Symbol]
        # @return [NextStep]
        def step(key)
          NextStep.new(action: I18n.t("#{SCOPE}.#{key}.action"), purpose: I18n.t("#{SCOPE}.#{key}.purpose"))
        end
      end
    end
  end
end
