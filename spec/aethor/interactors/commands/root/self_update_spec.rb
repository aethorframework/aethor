# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Commands::Root::SelfUpdate do
  include_context "with self-update doubles"

  let(:install_kind) { instance_double(Aethor::Support::InstallKind, kind:, root: "/work/aethor") }
  let(:context_extra) { { install_kind: } }

  context "with a Bundler installation" do
    let(:kind) { :bundler }

    it "delegates to the Bundler step" do
      run_step
      expect(shell).to said?(/managed by Bundler/)
    end
  end

  context "with an unknown installation" do
    let(:kind) { :unknown }

    it "fails with a neutral message" do
      expect(run_step.error).to start_with("Could not tell how aethor was installed")
    end
  end
end
