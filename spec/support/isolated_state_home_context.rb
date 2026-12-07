# frozen_string_literal: true

require "fileutils"
require "tmpdir"

# Points XDG_STATE_HOME and XDG_DATA_HOME at throwaway directories for one example.
RSpec.shared_context "with an isolated state home" do
  let(:env_scope) { CommunitySpecHelpers::EnvScope.new }
  let(:state_home) { Dir.mktmpdir("aethor-state-home-") }
  let(:data_home) { Dir.mktmpdir("aethor-data-home-") }

  around do |example|
    env_scope.with("XDG_STATE_HOME" => state_home, "XDG_DATA_HOME" => data_home) { example.run }
  ensure
    FileUtils.rm_rf([state_home, data_home])
  end
end
