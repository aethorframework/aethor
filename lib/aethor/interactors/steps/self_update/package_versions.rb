# frozen_string_literal: true

require "rubygems"

require_relative "../../../extensions"
require_relative "../../../support/gem_server"

module Aethor
  module Interactors
    module Steps
      module SelfUpdate
        # Installed and latest versions of the packages that make up this installation.
        #
        # The packages are those registered by extensions (+extension.packages+) followed by
        # +aethor+, so a package that pins +aethor+ is updated first and pulls its version.
        class PackageVersions
          GEM_NAME = "aethor"

          # One package with its installed and latest versions.
          Row = Data.define(:name, :current, :latest) do
            # @return [Boolean] whether the gem server knows a stable release
            def published?
              latest ? true : false
            end

            # @return [Symbol] +:unpublished+, +:outdated+ or +:current+
            def state
              return :unpublished unless published?

              outdated? ? :outdated : :current
            end

            # @return [Boolean]
            def outdated?
              return false unless published?

              !current || latest > current
            end

            # @param not_installed [String] shown when nothing is installed
            # @return [Hash] interpolation values for report lines
            def line_attrs(not_installed)
              { name:, current: current || not_installed, latest: }
            end
          end

          class << self
            # @return [Array<String>] extension packages first, then +aethor+
            def names
              (Extensions.packages - [GEM_NAME]).uniq + [GEM_NAME]
            end

            # @return [String] the +bundle update+ command for these packages (aethor first)
            def bundle_update_command
              (["bundle", "update", GEM_NAME] + (names - [GEM_NAME])).join(" ")
            end
          end

          # Installed versions of a package.
          module InstalledVersions
            module_function

            # Version of +name+ the process runs, or the newest installed one.
            #
            # @param name [String]
            # @return [Gem::Version, nil]
            def call(name)
              Gem.loaded_specs[name]&.version || newest(name)
            end

            # @param name [String]
            # @return [Gem::Version, nil] newest version on disk, re-reading the installed specs
            def newest(name)
              Gem::Specification.reset
              Gem::Specification.find_all_by_name(name).map(&:version).max
            end
          end

          # @param server [#latest]
          # @param installed [#call] name -> installed version
          # @param names [Array<String>]
          def initialize(server: Support::GemServer.new, installed: InstalledVersions, names: PackageVersions.names)
            @server = server
            @installed = installed
            @names = names
          end

          # @return [Array<Row>] in update order
          # @raise [Support::GemServer::Unavailable]
          def rows
            @names.map { |name| Row.new(name:, current: @installed.call(name), latest: @server.latest(name)) }
          end
        end
      end
    end
  end
end
