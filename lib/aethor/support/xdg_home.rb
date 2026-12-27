# frozen_string_literal: true

module Aethor
  module Support
    # Per-user directories of aethor, following the XDG base directory layout.
    #
    # Each directory is +<base>/aethor+. The base is the matching +XDG_*_HOME+ variable
    # when it is set to an absolute path, otherwise the XDG default under the home
    # directory. Values are computed on every call, never at load time.
    class XdgHome
      APP_DIR = "aethor"
      BASES = {
        state: ["XDG_STATE_HOME", %w[.local state]],
        data: ["XDG_DATA_HOME", %w[.local share]],
        cache: ["XDG_CACHE_HOME", [".cache"]],
        config: ["XDG_CONFIG_HOME", [".config"]],
      }.freeze

      class << self
        # @return [String] +$XDG_STATE_HOME/aethor+ or +~/.local/state/aethor+
        def state_dir
          new.state_dir
        end

        # @return [String] +$XDG_DATA_HOME/aethor+ or +~/.local/share/aethor+
        def data_dir
          new.data_dir
        end

        # @return [String] +$XDG_CACHE_HOME/aethor+ or +~/.cache/aethor+
        def cache_dir
          new.cache_dir
        end

        # @return [String] +$XDG_CONFIG_HOME/aethor+ or +~/.config/aethor+
        def config_dir
          new.config_dir
        end
      end

      # @param env [#[]] environment variables
      # @param home [String, nil] home directory (defaults to +Dir.home+)
      def initialize(env: ENV, home: nil)
        @env = env
        @home = home
      end

      # @return [String]
      def state_dir = directory(:state)

      # @return [String]
      def data_dir = directory(:data)

      # @return [String]
      def cache_dir = directory(:cache)

      # @return [String]
      def config_dir = directory(:config)

      private

      def directory(kind)
        variable, default = BASES.fetch(kind)
        File.join(base(variable, default), APP_DIR)
      end

      def base(variable, default)
        value = @env[variable].to_s.strip
        return File.expand_path(value) if value.start_with?(File::SEPARATOR)

        File.join(@home || Dir.home, *default)
      end
    end
  end
end
