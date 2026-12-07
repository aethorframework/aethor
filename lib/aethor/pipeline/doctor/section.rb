# frozen_string_literal: true

require_relative "../../adapters/hooks"

module Aethor
  module Pipeline
    module Doctor
      # The parts of the report a person recognises, each of several checks: +:workspace+, +:machine+,
      # +:containers+ and +:services+. A check names its section with the hook +section+; one that does not
      # (an extension's) belongs to the workspace.
      module Section
        SCOPE = "pipeline.doctor.section"
        ORDER = %i[workspace machine containers services].freeze
        DEFAULT = :workspace

        # The findings of one section.
        Group = Data.define(:name, :findings) do
          # @return [String]
          def label
            I18n.t("#{SCOPE}.#{name}.label")
          end

          # @return [Array<Finding>]
          def problems
            findings.select(&:problem?)
          end

          # @return [Finding] an error when there is one, else the first problem
          def worst
            problems.partition(&:error?).flatten.first
          end

          # @return [Array<String>] the lines of its problems
          def problem_lines
            problems.flat_map(&:problem_lines)
          end

          # @return [String] what an all-clear section line says: the notes of its checks, or what it covers
          def summary
            notes = findings.filter_map(&:note)
            notes.empty? ? I18n.t("#{SCOPE}.#{name}.all_clear") : notes.join(", ")
          end
        end

        module_function

        # @param check [Class]
        # @return [Symbol]
        def of(check)
          section = Adapters::Hooks.call(check, :section)
          ORDER.include?(section) ? section : DEFAULT
        end

        # @param findings [Array<Finding>]
        # @return [Array<Group>] the sections that have findings, in {ORDER}
        def groups(findings)
          grouped = findings.group_by(&:section)
          ORDER.filter_map { |name| Group.new(name:, findings: grouped[name]) if grouped.key?(name) }
        end

        # @param groups [Array<Group>]
        # @return [Integer] the width of the longest label
        def label_width(groups)
          groups.map { |group| group.label.size }.max.to_i
        end
      end
    end
  end
end
