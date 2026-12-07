# frozen_string_literal: true

require "yaml"

module Aethor
  module Workspace
    module Apps
      module Contract
        module Standardize
          # Surgical removal of one service from the +services:+ map of pack `.aethor/workspace.yml`, the
          # inverse of {WorkspaceAppend}: the other entries, the comments and the blank lines stay as they are.
          class WorkspaceRemove
            # Preview or persisted outcome (`:changed`, `:unknown_alias`, `:missing_file`).
            Result = Data.define(:status, :body)

            # Workspace YAML text: where the entry of a service starts and ends.
            class Source
              HEADER = /\Aservices:\s*$/
              TOP_LEVEL = /\A[A-Za-z]/

              # @param body [String]
              def initialize(body)
                @body = body
                @lines = body.lines
              end

              # @param app_alias [String]
              # @return [Result]
              def preview(app_alias)
                first = entry_start(app_alias)
                return Result.new(status: :unknown_alias, body: @body) unless first

                Result.new(status: :changed, body: without(first...entry_end(first)))
              end

              private

              def without(range)
                @lines.each_with_index.reject { |_line, index| range.cover?(index) }.map(&:first).join
              end

              # @return [Integer, nil] the line of +  alias:+ inside +services:+
              def entry_start(app_alias)
                key = /\A\s+#{Regexp.escape(app_alias)}:\s*(?:#.*)?\z/
                services_range.find { |index| @lines.fetch(index).chomp.match?(key) }
              end

              # The end of the entry: its deeper lines, without the blank lines that follow them.
              def entry_end(first)
                indent = indent_of(first)
                inner = ((first + 1)...services_range.end).take_while { |index| inside?(index, indent) }
                (inner.reverse.find { |index| content?(index) } || first) + 1
              end

              def content?(index)
                !@lines.fetch(index).strip.empty?
              end

              def inside?(index, indent)
                !content?(index) || indent_of(index) > indent
              end

              def indent_of(index)
                @lines.fetch(index)[/\A */].size
              end

              def services_range
                @_services_range ||= begin
                  header = @lines.index { |line| line.match?(HEADER) }
                  header ? ((header + 1)...next_top_level(header)) : (0...0)
                end
              end

              def next_top_level(header)
                following = @lines.each_index.drop(header + 1)
                following.find { |index| @lines.fetch(index).match?(TOP_LEVEL) } || @lines.size
              end
            end

            # @param path [String] the +workspace.yml+
            # @param app_alias [String] the service to remove
            def initialize(path:, app_alias:)
              @path = path
              @app_alias = app_alias
            end

            # @return [Result]
            def call
              return Result.new(status: :missing_file, body: nil) unless File.file?(@path)

              Source.new(File.read(@path)).preview(@app_alias)
            end

            # Writes when {#call} status is `:changed`.
            #
            # @return [Result]
            def write
              result = call
              File.write(@path, result.body) if result.status == :changed
              result
            end
          end
        end
      end
    end
  end
end
