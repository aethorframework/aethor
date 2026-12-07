# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalUtilities do
  subject(:names) { described_class.for_modules(modules, registry:).map(&:module_name) }

  let(:registry) { Aethor::Pipeline::Modules::Registry.load }
  let(:modules) { %w[mkcert postgres prometheus redis traefik] }

  it "lists the catalog rows, then the other routed modules" do
    expect(names).to eq(%w[postgres traefik prometheus])
  end

  context "without routed modules" do
    let(:modules) { %w[postgres redis] }

    it { is_expected.to eq(%w[postgres]) }
  end
end
