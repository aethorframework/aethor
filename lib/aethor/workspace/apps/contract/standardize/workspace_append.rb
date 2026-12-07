# frozen_string_literal: true

require "yaml"

require_relative "../../../../pipeline/pack/workspace/schema"

module Aethor
  module Workspace
    module Apps
      module Contract
        module Standardize
          # Surgical `services:` map append for pack `.aethor/workspace.yml` (preserves comments).
          class WorkspaceAppend
            # Preview or persisted splice outcome (`:changed`, `:duplicate_alias`, …).
            Result = Data.define(:status, :body)

            # Workspace YAML text: service-key lookup and comment-preserving map splice.
            class Source
              TOP_LEVEL = /\A[A-Za-z]/
              HEADER = /\Aservices:\s*$/

              def initialize(body)
                @body = body
                @lines = body.lines
              end

              # @param app_alias [String]
              # @param entry [String]
              # @return [Result]
              def preview(app_alias, entry)
                return result(:duplicate_alias) if aliases.include?(app_alias)
                return result(:missing_services) unless header?

                result(:changed, splice(entry))
              end

              private

              def aliases
                Array(Hash.try_convert(raw_services)&.keys).map(&:to_s)
              end

              def raw_services
                YAML.safe_load(@body)&.fetch("services", nil)
              end

              def header?
                @lines.any? { |line| line.match?(HEADER) }
              end

              def splice(entry)
                at = insertion_index
                @lines.insert(at, entry)
                pad_before_next_key(at)
                @lines.join
              end

              def pad_before_next_key(at)
                following = at + 1
                return unless following < @lines.size && @lines[following].match?(TOP_LEVEL)

                @lines.insert(following, "\n")
              end

              def insertion_index
                (last_service_line || header_index) + 1
              end

              def last_service_line
                ((header_index + 1)...next_key).reverse_each.find { |index| content_at?(index) }
              end

              def next_key
                ((header_index + 1)...line_count).find { |index| top_level_at?(index) } || line_count
              end

              def line_count
                @lines.size
              end

              def top_level_at?(index)
                @lines.fetch(index).match?(TOP_LEVEL)
              end

              def content_at?(index)
                !@lines.fetch(index).strip.empty?
              end

              def header_index
                @lines.index { |line| line.match?(HEADER) }
              end

              def result(status, body = @body)
                Result.new(status:, body:)
              end
            end

            def initialize(path:, app_alias:, remote:, branch: Pipeline::Pack::Workspace::Schema::DEFAULT_BRANCH)
              @path = path
              @app_alias = app_alias
              @remote = remote
              @branch = branch
            end

            # @return [Result]
            def call
              return Result.new(status: :missing_file, body: nil) unless File.file?(@path)

              Source.new(File.read(@path)).preview(@app_alias, entry_text)
            end

            # Writes when {#call} status is `:changed`.
            # @return [Result]
            def write
              result = call
              File.write(@path, result.body) if result.status == :changed
              result
            end

            private

            def entry_text
              [
                "  #{@app_alias}:",
                "    repository:",
                "      remote: #{@remote}",
                "      branch: #{@branch}",
                "",
              ].join("\n")
            end
          end
        end
      end
    end
  end
end
