# frozen_string_literal: true

require_relative "../adapters/registry"
require_relative "host_file"

module Aethor
  module Config
    # Resolves the Git hook manager the host chose (+hook_manager+ of the host's file), else the default adapter.
    module HookManager
      KEY = "hook_manager"

      class << self
        # @return [String] the chosen hook manager id
        def name
          HostFile.default.value(KEY) || Adapters::Registry.ids(:hook_managers).first
        end

        # @return [Class] the hook manager adapter
        # @raise [KeyError] when no adapter has that id
        def adapter
          chosen = name
          Adapters::Registry.find(:hook_managers, chosen) ||
            raise(KeyError, "Hook manager adapter not found: #{chosen}")
        end
      end
    end
  end
end
