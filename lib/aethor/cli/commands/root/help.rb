# frozen_string_literal: true

require_relative "../root"
require_relative "../../command"
require_relative "../../command_loader"
require_relative "../../public_contract"
require_relative "../../../support/kit"

module Aethor
  module Cli
    module Commands
      class Root
        # Root +aethor help+ command: Docker-style catalog, or Thor detail for one path.
        #
        # Registered for discovery ({PublicContract}) while +Aethor::CLI#help+
        # remains the dispatch entry (Thor’s built-in help hook). Routing lives here;
        # bare help uses {HelpCatalog}, otherwise Thor +command_help+ / namespace tables.
        class Help < Command
          SCOPE = "cli.commands.root.help"

          desc "help [COMMAND]", I18n.t("#{SCOPE}.desc")
          long_desc long_help(SCOPE)
          # Invoked only if Thor dispatches into this registered class directly.
          #
          # @param command [String, nil]
          # @return [void]
          def help(command = nil, *)
            self.class.call(shell, command)
          end

          default_task :help

          class << self
            # Thor gives every registered class a +help+ command of its own ("Describe subcommands…"),
            # which would replace this one and its description in +aethor help help+.
            #
            # @return [void]
            def subcommand_help(_name); end

            # @return [String]
            def description
              I18n.t("#{SCOPE}.desc")
            end

            # Dispatch root help from +Aethor::CLI#help+.
            #
            # @param shell [Thor::Shell]
            # @param command [String, nil]
            # @return [void]
            def call(shell, command = nil)
              return render(shell) unless command

              tokens = command.split(/\s+/)
              return namespace_help(shell, tokens.first) if single_namespace?(tokens)
              return path_help(shell, tokens) if tokens.length >= 2

              root_command_help(shell, command)
            end

            # The catalog. On a terminal that shows the logo, the usage and the global options sit beside it,
            # under the version, when they fit; elsewhere they open and close the catalog.
            #
            # @param shell [Thor::Shell]
            # @param terminal [AethorKit::Logo::Terminal]
            # @return [void]
            def render(shell, terminal = AethorKit::Logo::Terminal.detect)
              art = logo_with_header(shell, terminal)
              return HelpCatalog.render(shell, AethorKit::Logo.lines(terminal)) if art.empty?

              art.each { |line| shell.say(line) }
              HelpCatalog.render_commands(shell)
            end

            # @param shell [Thor::Shell]
            # @param terminal [AethorKit::Logo::Terminal]
            # @return [Array<String>] the logo with the usage and the options beside it; none when the terminal
            #   shows no logo or they do not fit
            def logo_with_header(shell, terminal)
              header = HelpCatalog.header(shell)
              AethorKit::Logo.fits?(terminal, header) ? AethorKit::Logo.lines(terminal, side: header) : []
            end

            # @param path [String] public path (+doctor+, +tools install+, …)
            # @return [String]
            def description_for(path)
              HelpCatalog.description_for(path)
            end

            # @param segments [Array<String>] namespace then verb path tokens
            # @return [Class, nil]
            def verb_class(*segments)
              HelpCatalog.verb_class(*segments)
            end

            private

            def single_namespace?(tokens)
              tokens.one? && PublicContract.typed_namespace_keys.include?(tokens.first)
            end

            def namespace_help(shell, ns)
              shell.print_table(namespace_help_rows(ns))
            end

            def namespace_help_rows(ns)
              PublicContract.namespace_paths(ns).map { |path| [path, description_for(path)] }
            end

            def path_help(shell, tokens)
              resolved = verb_class(*tokens)
              path = tokens.join(" ")
              raise Thor::Error, I18n.t("#{SCOPE}.errors.command_not_found", path: path) unless resolved

              task_name = CommandLoader.thor_register_name(tokens.last)
              resolved.command_help(shell, task_name)
            end

            def root_command_help(shell, command)
              resolved = Aethor::CLI.subcommand_classes[CommandLoader.thor_register_name(command)]
              return Aethor::CLI.command_help(shell, command) unless resolved

              task = resolved.default_task || command
              resolved.command_help(shell, task)
            end
          end

          # Renders the Docker-style root +aethor help+ catalog from {PublicContract}.
          #
          # Layout: the usage and the global options (beside the logo, or as the first and last parts), one
          # section per group (Workspace → Runtime →
          # Applications → General), then typed extension namespaces, then CLI options.
          # Command descriptions share one column across sections; option columns are
          # sized independently.
          # Command-only options appear in detail help (+aethor help COMMAND+), not the catalog.
          class HelpCatalog
            LAYOUT = {
              indent: "  ",
              options_indent: "    ",
              gutter: 2,
            }.freeze
            CATALOG_SCOPE = "cli.commands.root.help.catalog"

            # One help section: title, command/option rows, and optional nested options.
            # +command_aligned+ rows share the catalog-wide command description column.
            Section = Data.define(:title, :rows, :options, :command_aligned)

            class << self
              # The whole catalog: +above+ (the logo, when it shows), the usage, the commands and the global
              # options.
              #
              # @param shell [Thor::Shell]
              # @param above [Array<String>]
              # @return [void]
              def render(shell, above = [])
                Renderer.new(shell, sections, lead: [*above, I18n.t("#{CATALOG_SCOPE}.usage"), ""]).call
              end

              # The commands alone, for a catalog whose usage and options are beside the logo ({header}).
              #
              # @param shell [Thor::Shell]
              # @return [void]
              def render_commands(shell)
                Renderer.new(shell, sections[...-1]).call
              end

              # @param shell [Thor::Shell]
              # @return [Array<String>] the usage, a blank line and the global options, as they show beside the
              #   logo
              def header(shell)
                rows = cli_options_section.rows
                width = ColumnFormatter.width("", rows)
                styled = rows.map { |row| ColumnFormatter.styled_row(shell, row, width) }
                [I18n.t("#{CATALOG_SCOPE}.usage"), "", *styled]
              end

              # @param path [String] public path (+doctor+, +tools install+, …)
              # @return [String]
              def description_for(path)
                # Thor +register+ rewrites Help's task to the generic subcommand
                # blurb; keep the public catalog text stable.
                return Help.description if path == "help"

                task_description(path) || I18n.t("#{CATALOG_SCOPE}.no_description")
              end

              # Walks namespace / nested-namespace / verb tokens to a command class.
              #
              # @param segments [Array<String>]
              # @return [Class, nil]
              def verb_class(*segments)
                cursor = walk_subcommand_classes(segments)
                return if cursor&.namespace?

                cursor
              end

              # @return [Array<Section>]
              def sections
                PublicContract.section_keys.map { |key| domain_section(key) } + [cli_options_section]
              end

              # @return [Section] the options every command takes
              def cli_options_section
                Section.new(
                  title: I18n.t("#{CATALOG_SCOPE}.cli_options"),
                  rows: OptionCollector.format_hash(Command.class_options),
                  options: [],
                  command_aligned: false,
                )
              end

              private

              def walk_subcommand_classes(segments)
                head = segments.first
                return unless head

                segments
                  .drop(1)
                  .reduce(Aethor::CLI.subcommand_classes[CommandLoader.thor_register_name(head)]) do |cursor, token|
                  break unless cursor

                  cursor.subcommand_classes[CommandLoader.thor_register_name(token)]
                end
              end

              def domain_section(key)
                paths = PublicContract.paths_for(key)
                Section.new(
                  title: PublicContract.section_class(key).namespace_title,
                  rows: paths.map { |path| catalog_row(path) },
                  options: OptionCollector.for_paths(paths),
                  command_aligned: true,
                )
              end

              def catalog_row(path)
                [path, description_for(path)]
              end

              def task_description(path)
                tokens = path.split(/\s+/)
                if tokens.one?
                  description_from_class(Aethor::CLI.subcommand_classes[CommandLoader.thor_register_name(path)], path)
                else
                  description_from_class(verb_class(*tokens), tokens.last)
                end
              end

              def description_from_class(command_class, name)
                return unless command_class

                task_for(command_class, name)&.description
              end

              def task_for(command_class, name)
                commands = command_class.all_commands
                register_as = CommandLoader.thor_register_name(name)
                commands[register_as] || commands[name] || commands.values.find do |entry|
                  entry.usage.to_s.split.first == name
                end
              end
            end

            # Collects and formats Thor options for help sections.
            # Section catalog options are the intersection across every command;
            # options that apply to only some commands stay in per-command detail help.
            module OptionCollector
              module_function

              # @param paths [Array<String>] public command paths of one section
              # @return [Array<Array<String>>]
              def for_paths(paths)
                per_verb = paths.filter_map do |path|
                  klass = HelpCatalog.verb_class(*path.split(/\s+/))
                  next unless klass

                  options_for(klass)
                end

                format_hash(shared_options(per_verb))
              end

              # @param options_hash [Hash{Symbol => Thor::Option}]
              # @return [Array<Array<String>>]
              def format_hash(options_hash)
                options_hash.sort_by { |name, _| name.to_s }.map do |_name, option|
                  [label_for(option), option.description.to_s]
                end
              end

              def shared_options(per_verb)
                return {} if per_verb.empty?

                shared_names = per_verb.map(&:keys).reduce(:&)
                shared_names.to_h { |name| [name, per_verb.first.fetch(name)] }
              end
              private_class_method :shared_options

              def options_for(verb_class)
                return {} unless verb_class

                merge_command_options(verb_class.all_commands.values)
              end
              private_class_method :options_for

              def merge_command_options(commands)
                commands.each_with_object({}) do |command, options|
                  merge_options!(options, command.options)
                end
              end
              private_class_method :merge_command_options

              def merge_options!(options, command_options)
                command_options.each { |name, option| options[name] ||= option }
              end
              private_class_method :merge_options!

              def label_for(option)
                label = flags_for(option).join(", ")
                return label if option.type == :boolean

                "#{label} #{banner_for(option)}"
              end
              private_class_method :label_for

              def flags_for(option)
                aliases = Array(option.aliases).map(&:to_s)
                short, long = aliases.partition { |flag| flag.match?(/\A-\w\z/) }
                primary = "--#{option.name.to_s.tr('_', '-')}"
                (short + long + [primary]).uniq
              end
              private_class_method :flags_for

              def banner_for(option)
                banner = option.banner.to_s
                banner.empty? ? option.type.to_s : banner
              end
              private_class_method :banner_for
            end

            # Column width + padded row formatting for help catalog sections.
            module ColumnFormatter
              module_function

              # @param indent [String]
              # @param rows [Array<Array<String>>]
              # @return [Integer]
              def width(indent, rows)
                gutter = LAYOUT.fetch(:gutter)
                indent_size = indent.length
                labels = rows.map(&:first)
                return indent_size + gutter if labels.empty?

                indent_size + labels.map(&:length).max + gutter
              end

              # A row of a section without its indent: the label in Ice, bold, padded to +width+ (which counts
              # the indent), then the description in Fog.
              #
              # @param shell [Thor::Shell]
              # @param row [Array(String, String)] label + description
              # @param width [Integer] the column the description starts at, after the indent
              # @return [String]
              def styled_row(shell, row, width)
                label, description = row
                ink = AethorKit::Style.on(shell)
                padding = " " * [width - label.length, LAYOUT.fetch(:gutter)].max
                "#{ink.strong(label)}#{padding}#{ink.muted(description)}"
              end
            end

            # Writes aligned help sections to a Thor shell.
            class Renderer
              # @param shell [Thor::Shell]
              # @param sections [Array<Section>]
              # @param lead [Array<String>] the lines before the sections
              def initialize(shell, sections, lead: [])
                @shell = shell
                @lead = lead
                @sections = sections
                @command_column = ColumnFormatter.width(
                  LAYOUT.fetch(:indent),
                  @sections.select(&:command_aligned).flat_map(&:rows),
                )
              end

              # @return [void]
              def call
                @lead.each { |line| say(line) }
                @sections.each_with_index { |section, index| render_section(section, index) }
              end

              private

              def render_section(section, index)
                blank unless index.zero?
                say("#{AethorKit::Style.on(@shell).accent(section.title)}:")
                emit_section_rows(section)
                options = section.options
                render_nested_options(options) if options.any?
              end

              def emit_section_rows(section)
                indent = LAYOUT.fetch(:indent)
                rows = section.rows
                width = section.command_aligned ? @command_column : ColumnFormatter.width(indent, rows)
                emit_rows(indent, rows, width)
              end

              def render_nested_options(options)
                blank
                say("#{LAYOUT.fetch(:indent)}#{I18n.t("#{CATALOG_SCOPE}.options_heading")}")
                indent = LAYOUT.fetch(:options_indent)
                emit_rows(indent, options, ColumnFormatter.width(indent, options))
              end

              def emit_rows(indent, rows, width)
                rows.each { |row| say("#{indent}#{ColumnFormatter.styled_row(@shell, row, width - indent.length)}") }
              end

              def say(text)
                @shell.say(text)
              end

              def blank
                say("")
              end
            end
            private_constant :Renderer
          end
          private_constant :HelpCatalog
        end
      end
    end
  end
end
