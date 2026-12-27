# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::Loader do
  include_context "with a seeded pack"

  let(:bundle) { described_class.load(root) }

  it "loads only the local configuration without extensions" do
    expect(bundle.configurations.keys).to eq(["local"])
  end

  it "ignores unsupported files" do
    write_configuration("other/review.yml")
    expect(bundle.configurations.keys).to eq(["local"])
  end

  it "lists unsupported files" do
    write_configuration("other/review.yml")
    expect(bundle.unsupported_configurations).to eq(["review"])
  end

  it "refuses a pack that still has local.yml, naming the release that moves it" do
    make_legacy_pack
    expect { bundle }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      /local\.yml is no longer read: install aethor 0\.10\.2 and run its aethor migrate/,
    )
  end

  it "refuses a pack that still has workstation.yml, saying where its content goes" do
    File.write(File.join(pack_dir, "workstation.yml"), "kind: Workstation\n")
    expect { bundle }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      /workstation\.yml is no longer read: install aethor 0\.10\.2/,
    )
  end

  it "refuses a pack that still has configurations/, saying where its files go" do
    write_configuration("configurations/local.yml")
    expect { bundle }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      /configurations is no longer read: install aethor 0\.10\.2/,
    )
  end

  it "names every retired entry the pack still has" do
    write_configuration("workstation.yml")
    write_configuration("configurations/local.yml")
    expect { bundle }.to raise_error(Aethor::Pipeline::Pack::ValidationError, /workstation\.yml .*; .*configurations /)
  end

  it "raises a pack error with the message of an invalid workspace.yml" do
    path = Aethor::Pipeline::Pack::Paths.workspace_path(root)
    File.write(path, File.read(path).sub(/remote: .*/, "remote: /local/path"))
    expect { bundle }.to raise_error(Aethor::Pipeline::Pack::ValidationError, /must be scp-like SSH/)
  end

  context "with a kind registered" do
    before do
      register_fake_kind.call
      write_configuration("extra/one.yml")
    end

    it "loads the kind's documents next to local" do
      expect(bundle.configurations.keys).to eq(%w[local one])
    end

    it "builds the document with the kind's contract" do
      expect(bundle.configurations.fetch("one")).to eq(FakeConfigurationKind::Document.new(name: "sample"))
    end

    it "raises the contract's messages for an invalid file" do
      write_configuration("extra/two.yml", "other: 1\n")
      expect { bundle }.to raise_error(Aethor::Pipeline::Pack::ValidationError, /name is required/)
    end
  end

  context "when the selected variant turns off what a service relies on" do
    include_context "with a contract pack"

    before do
      write_service_manifest("app", {})
      write_variant("lean", capabilities: { "database" => false })
      select_profile("lean")
    end

    it "refuses the pack" do
      expect { bundle }
        .to raise_error(Aethor::Pipeline::Pack::ValidationError, /lean\.yml: turns off capabilities\.database/)
    end
  end
end
