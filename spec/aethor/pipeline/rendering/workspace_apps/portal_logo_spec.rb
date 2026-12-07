# frozen_string_literal: true

require "aethor/boot/community"
require "aethor/pipeline/rendering/workspace_apps/portal_logo"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalLogo do
  it "inlines a bundled logo in the text color of its card" do
    expect(described_class.html("redis"))
      .to start_with('<svg class="logo" aria-hidden="true"')
      .and include('fill="currentColor"')
  end

  it "drops the logo title, which the card already names" do
    expect(described_class.html("redis")).not_to include("<title>")
  end

  it "falls back to the initial of a tool without a logo" do
    expect(described_class.html("mailpit")).to eq('<span class="logo logo-initial" aria-hidden="true">M</span>')
  end

  it "never reads outside the icons directory" do
    expect(described_class.html("../index.html")).to include("logo-initial")
  end

  it "bundles a logo for every module except mailpit and mkcert" do
    modules = Aethor::Pipeline::Modules::Registry.load.all.map { |doc| doc.metadata.name }
    expect(modules.reject { |name| described_class.html(name).start_with?("<svg") }).to eq(%w[mailpit mkcert])
  end
end
