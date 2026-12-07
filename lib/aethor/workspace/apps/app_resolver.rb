# frozen_string_literal: true

require_relative "../repositories/repository_catalog"

module Aethor
  module Workspace
    module Apps
      # Resolves the workspace application a command targets: the +APP+ argument,
      # the checkout around +Dir.pwd+, or (for one-app commands) the only app.
      # Operator cwd is the process working directory; the product root is
      # +Pipeline::ProductRoot+, not this class.
      class AppResolver
        class << self
          # @param application [String, nil] explicit +APP+ argument
          # @param cwd [String] working directory when +application+ is blank;
          #   defaults to +Dir.pwd+
          # @return [Array(Symbol, String), Symbol] +[:ok, service]+, +:unknown+,
          #   +:outside+, or +:ambiguous+
          def resolve(application: nil, cwd: Dir.pwd)
            name = application.to_s.strip
            return named(name) unless name.empty?

            resolve_from_cwd(File.expand_path(cwd))
          end

          # Like {.resolve}, but outside every checkout the only app of the workspace
          # is the target. +:none+ when no checkout is present.
          #
          # @param application [String, nil]
          # @param cwd [String]
          # @return [Array(Symbol, String), Symbol]
          def resolve_one(application: nil, cwd: Dir.pwd)
            outcome = resolve(application:, cwd:)
            outcome == :outside ? only_app : outcome
          end

          # @param name [String, nil]
          # @return [Boolean] whether +name+ is a service of workspace.yml
          def known?(name)
            names.include?(name.to_s)
          end

          # @return [Array<String>] service names of workspace.yml
          def names
            Workspace::Repositories::RepositoryCatalog.entries.map(&:name)
          end

          private

          # @param name [String]
          # @return [Array(Symbol, String), Symbol]
          def named(name)
            known?(name) ? [:ok, name] : :unknown
          end

          # @return [Array(Symbol, String), Symbol]
          def only_app
            present = present_repos
            return :none if present.empty?
            return :outside unless present.one?

            [:ok, present.first.name]
          end

          # @param cwd [String]
          # @return [Array(Symbol, String), Symbol]
          def resolve_from_cwd(cwd)
            matches = matching_repos(cwd)
            return :outside if matches.empty?

            pick_longest(matches)
          end

          # @param cwd [String]
          # @return [Array<Aethor::Config::Entries::Repository>]
          def matching_repos(cwd)
            present_repos.select { |repo| under_repo?(cwd, repo.absolute_path) }
          end

          # @param matches [Array<Aethor::Config::Entries::Repository>]
          # @return [Array(Symbol, String), Symbol]
          def pick_longest(matches)
            best = longest_path_matches(matches)
            return :ambiguous if best.size > 1

            [:ok, best.first.name]
          end

          # @param matches [Array<Aethor::Config::Entries::Repository>]
          # @return [Array<Aethor::Config::Entries::Repository>]
          def longest_path_matches(matches)
            by_length = matches.group_by { |repo| expanded_length(repo) }
            by_length.fetch(by_length.keys.max)
          end

          # @param repo [Aethor::Config::Entries::Repository]
          # @return [Integer]
          def expanded_length(repo)
            File.expand_path(repo.absolute_path).length
          end

          # @return [Array<Aethor::Config::Entries::Repository>]
          def present_repos
            Workspace::Repositories::RepositoryCatalog.present_entries
          end

          # @param cwd [String]
          # @param root [String]
          # @return [Boolean]
          def under_repo?(cwd, root)
            expanded_root = File.expand_path(root)
            cwd == expanded_root || cwd.start_with?("#{expanded_root}/")
          end
        end
      end
    end
  end
end
