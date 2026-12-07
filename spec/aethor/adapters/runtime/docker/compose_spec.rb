# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Runtime::Docker::Compose do
  let(:scope) { described_class::SCOPE }
  let(:runner) { Aethor::Support::ProcessRunner }
  let(:plugin) { Struct.new(:success).new(true) }

  before do
    allow(runner).to receive(:capture).with("docker", "compose", "version").and_return(plugin)
    allow(Aethor::Support::HostOs).to receive(:os_key).and_return(:linux)
  end

  it "reports the plugin as available when docker compose answers" do
    expect(described_class.availability).to eq(Aethor::Pipeline::Runtime::AvailabilityResult.ok)
  end

  context "when the plugin is missing and no standalone compose exists" do
    let(:plugin) { Struct.new(:success).new(false) }

    before do
      allow(Aethor::Support::CommandCheck)
        .to receive(:new).with("docker-compose")
        .and_return(instance_double(Aethor::Support::CommandCheck, passes?: false))
    end

    it "asks to install it" do
      expect(described_class.availability).to have_attributes(
        reason: :compose_unavailable,
        message: I18n.t("#{scope}.unavailable"),
        resolution: I18n.t("#{scope}.install_resolution.linux"),
      )
    end
  end

  context "when only the standalone docker-compose exists" do
    let(:plugin) { Struct.new(:success).new(false) }

    before do
      allow(Aethor::Support::CommandCheck)
        .to receive(:new)
        .with("docker-compose")
        .and_return(instance_double(Aethor::Support::CommandCheck, passes?: true))
    end

    it "points to the plugin" do
      expect(described_class.availability.resolution).to eq(I18n.t("#{scope}.plugin_resolution.linux"))
    end
  end
end
