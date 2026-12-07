# frozen_string_literal: true

RSpec.describe Aethor::Interactors::Steps::SelfUpdate::Bundler do
  include_context "with self-update doubles"

  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:rows) { [SelfUpdateRows.build("aethor", "0.1.0", "0.2.0")] }

  around do |example|
    reset.call { example.run }
  end

  it "prints the bundle update command" do
    run_step
    expect(shell).to said?("This installation is managed by Bundler. Run: bundle update aethor")
  end

  it "names extension packages after aethor" do
    Aethor::Extensions.register("sample") { |extension| extension.packages("sample-a") }
    run_step
    expect(shell).to said?(/bundle update aethor sample-a\z/)
  end

  it "succeeds without --check" do
    expect(run_step).to be_success
  end

  it "does not look up versions without --check" do
    run_step
    expect(package_versions).not_to have_received(:rows)
  end

  context "with --check and an update available" do
    let(:flags) { { check: true } }

    it "fails so scripts see exit 1" do
      expect(run_step).to be_failure
    end

    it "reports the versions" do
      run_step
      expect(shell).to said?("aethor 0.1.0 -> 0.2.0")
    end
  end
end
