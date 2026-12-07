# frozen_string_literal: true

require "fileutils"
require "open3"
require "rbconfig"

module Dev
  module DeadCode
    # Runs the commands that are safe on any machine, from the checkout, with coverage on.
    #
    # The suite calls most code through doubles; a real run shows what a user's command reaches. Each
    # command runs in its own process against a copy of the sample pack under tmp/dead_code/, with its
    # own XDG directories, so nothing of the machine's own aethor state is read or written.
    #
    # Commands that start, stop or remove containers, clone repositories, install tools or reach the
    # network (`init`, `add`, `remove`, `sync`, `up`, `down`, `restart`, `rebuild`, `implode`,
    # `self-update`) are not run. The report lists their code as judged by the suite alone.
    class RunVerbs
      ROOT = File.expand_path("../..", __dir__)
      WORK = File.join(ROOT, "tmp", "dead_code", "verbs")
      HELP_VERBS = %w[
        init
        add
        remove
        sync
        up
        down
        restart
        status
        logs
        rebuild
        profile
        plan
        shell
        exec
        test
        debug
        doctor
        help
        self-update
        implode
      ].freeze
      RUNS = [
        %w[--version],
        %w[help],
        *HELP_VERBS.map { |verb| ["help", verb] },
        %w[doctor],
        %w[doctor -v],
        %w[plan],
        %w[plan -v],
        %w[status],
        %w[status -v],
        %w[profile],
        %w[profile missing],
        %w[logs --no-follow],
        %w[shell],
        %w[exec missing true],
        %w[test],
        %w[debug],
        %w[unknown-command],
      ].freeze

      # One command line and how it ended.
      Run = Data.define(:argv, :status, :output) do
        # @return [String]
        def to_s
          "aethor #{argv.join(" ")} (exit #{status})"
        end
      end

      # @param root [String] the checkout
      # @param work [String] where the product root and the XDG directories are created
      def initialize(root: ROOT, work: WORK)
        @root = root
        @work = work
      end

      # @return [Array<Run>]
      def call
        prepare
        RUNS.map { |argv| run(argv) }
      end

      private

      def prepare
        FileUtils.rm_rf(@work)
        FileUtils.mkdir_p(product_root)
        FileUtils.cp_r(File.join(@root, "examples", "workspace-pack"), File.join(product_root, ".aethor"))
      end

      def run(argv)
        command = [RbConfig.ruby, "-r#{File.join(__dir__, "coverage")}", "-Ilib", "-Ivendor", "bin/aethor", *argv]
        output, status = Open3.capture2e(environment(argv), *command, chdir: @root, stdin_data: "")
        Run.new(argv:, status: status.exitstatus, output:)
      end

      def environment(argv)
        xdg = %w[state data cache config].to_h { |kind| ["XDG_#{kind.upcase}_HOME", File.join(@work, "xdg", kind)] }
        xdg.merge(
          "DEAD_CODE_COVERAGE" => "verb:#{argv.join(" ")}",
          "AETHOR_PRODUCT_ROOT" => product_root,
          "THOR_COLUMNS" => "80",
        )
      end

      def product_root
        File.join(@work, "workspace")
      end
    end
  end
end
