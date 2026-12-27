# frozen_string_literal: true

require "json"

require_relative "../../support/process_runner"
require_relative "../../support/verbosity"
require_relative "compose_file_args"
require_relative "image_availability"

module Aethor
  module Pipeline
    module Runtime
      # Decides which Compose services +up+ can start, so one unavailable image or one failed
      # build does not stop the others.
      #
      # It pulls the prebuilt images (+pull --ignore-pull-failures+) and leaves out every
      # service whose image is still not on this machine. Then it builds each service that has
      # a build section, one at a time, and leaves out the ones that fail. Every service that
      # depends on a left-out one is left out too.
      class ComposeStartPlan
        # +services+ is +nil+ when nothing is left out (start what was requested, as before).
        # +skipped+ maps each left-out service to its reason: +[:image, image]+, +[:build, name]+
        # or +[:depends_on, names]+.
        Plan = Data.define(:services, :skipped) do
          # @return [Boolean]
          def partial? = !skipped.empty?

          # @return [Boolean] whether nothing can be started
          def empty? = partial? && services.empty?

          # @param request [ExecuteRequest]
          # @return [ExecuteRequest] limited to the startable services when some are left out
          def restrict(request)
            partial? ? request.with(services:) : request
          end
        end

        FULL = Plan.new(services: nil, skipped: {}.freeze)

        # @param compose_command [Array<String>] the runtime's Compose command line ({Pipeline::Runtime::Adapter.compose_cli})
        # @param artifact_path [String, Pathname]
        # @param runner [#capture, #call]
        # @param registry [ImageRegistry, nil] the runtime's registry of unqualified names
        def initialize(compose_command, artifact_path, runner: Support::ProcessRunner, registry: nil)
          @compose_command = compose_command
          @artifact_path = artifact_path
          @runner = runner
          @registry = registry
        end

        # @param requested [Array<String>] services asked for (empty means all)
        # @return [Plan]
        def call(requested = [])
          services = config_services
          return FULL unless services

          ServiceSelection.new(services, requested).then { |selection| plan_for(selection) }
        end

        private

        def plan_for(selection)
          pull(selection.prebuilt)
          failures = unavailable_images(selection)
          failures.merge!(failed_builds(selection, failures.keys))
          failures.empty? ? FULL : selection.without(failures)
        end

        def unavailable_images(selection)
          images = ImageAvailability.new(@compose_command.first, runner: @runner, registry: @registry)
          selection.missing(images).to_h { |name| [name, [:image, selection.image(name)]] }
        end

        # Builds one service at a time, skipping those that depend on a failed one. The build
        # output streams with +-v+ only; otherwise the skipped report points to +aethor up -v+.
        def failed_builds(selection, blocked)
          selection.failed_builds(blocked) { |name| build(name) }
        end

        def build(name)
          argv = compose("build", name)
          Support::Verbosity.enabled? ? @runner.call(*argv) : @runner.capture(*argv).success
        end

        # @return [Hash{String => Hash}, nil] +services+ of +compose config+, or +nil+ when unreadable
        def config_services
          result = @runner.capture(*compose("config", "--format", "json"))
          return unless result.success

          JSON.parse(result.stdout).fetch("services", nil)
        rescue JSON::ParserError
          nil
        end

        def pull(names)
          return if names.empty?

          @runner.capture(*compose("pull", "--ignore-pull-failures", "--quiet", *names))
        end

        def compose(*trailing)
          [*@compose_command, *ComposeFileArgs.build(artifact_path: @artifact_path, trailing:)]
        end

        # +depends_on+ relations between Compose services, followed through every level.
        class DependencyTree
          # @param services [Hash{String => Hash}] +compose config+ services
          def initialize(services)
            @services = services
          end

          # @param name [String]
          # @return [Array<String>] every service +name+ depends on, directly or not
          def of(name, seen = [])
            direct(name).flat_map do |dependency|
              next [] if seen.include?(dependency)

              [dependency, *of(dependency, seen + [dependency])]
            end
          end

          # @param name [String]
          # @param others [Array<String>]
          # @return [Boolean] whether +name+ depends, directly or not, on one of +others+
          def depends_on_any?(name, others)
            of(name).intersect?(others)
          end

          # @param names [Array<String>]
          # @return [Array<String>] the other services that depend on one of +names+
          def dependents(names)
            @services.keys.select { |name| !names.include?(name) && depends_on_any?(name, names) }
          end

          private

          def direct(name)
            Array(@services.fetch(name, {})["depends_on"]&.keys)
          end
        end

        # The services an +up+ touches (requested ones plus their dependencies) and their images.
        class ServiceSelection
          # @param services [Hash{String => Hash}] +compose config+ services
          # @param requested [Array<String>]
          def initialize(services, requested)
            @services = services
            @requested = requested
            @tree = DependencyTree.new(services)
          end

          # @return [Array<String>] services with an image and no build section
          def prebuilt
            touched.select { |name| prebuilt?(name) }
          end

          # @param blocked [Array<String>] services already left out
          # @return [Array<String>] services with a build section that do not depend on +blocked+,
          #   dependencies before dependents
          def buildable(blocked)
            touched
              .select do |name|
                definition(name)["build"] && !blocked.include?(name) && !@tree.depends_on_any?(name, blocked)
              end
              .sort_by { |name| @tree.of(name).uniq.size }
          end

          # Builds the {#buildable} services in order, skipping those that depend on a failed one
          # (they are left out later as dependents).
          #
          # @param blocked [Array<String>]
          # @yieldparam name [String]
          # @yieldreturn [Boolean] whether the build succeeded
          # @return [Hash{String => Array}] each failed service and +[:build, name]+
          def failed_builds(blocked)
            failed = []
            buildable(blocked).each { |name| failed << name unless @tree.depends_on_any?(name, failed) || yield(name) }
            failed.to_h { |name| [name, [:build, name]] }
          end

          # @param images [ImageAvailability]
          # @return [Array<String>] prebuilt services whose image is not on this machine
          def missing(images)
            prebuilt.reject { |name| images.local?(image(name)) }
          end

          # @param name [String]
          # @return [String]
          def image(name)
            definition(name).fetch("image")
          end

          # @param failures [Hash{String => Array}] left-out services and their reasons
          # @return [Plan]
          def without(failures)
            skipped = failures.dup
            @tree.dependents(failures.keys).each do |name|
              skipped[name] = [:depends_on, blocked_dependencies(name, skipped)]
            end
            Plan.new(services: targets - skipped.keys, skipped: skipped.freeze)
          end

          private

          def targets
            @requested.empty? ? @services.keys : @requested
          end

          def touched
            targets.flat_map { |name| [name, *@tree.of(name)] }.uniq
          end

          def definition(name)
            @services.fetch(name, {})
          end

          def prebuilt?(name)
            image, build = definition(name).values_at("image", "build")
            image && !build
          end

          def blocked_dependencies(name, skipped)
            @tree.of(name).select { |dependency| skipped.key?(dependency) }.uniq
          end
        end
      end
    end
  end
end
