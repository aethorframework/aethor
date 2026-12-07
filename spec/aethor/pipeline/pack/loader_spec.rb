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

  context "with only workspace.yml in the pack" do
    let(:full) { described_class.load(root) }

    let(:workspace_only) do
      full
      FileUtils.rm(File.join(pack_dir, "local.yml"))
      described_class.load(root)
    end

    it "loads the same configurations as the full sample pack" do
      expect(workspace_only.configurations.transform_values(&:inspect).to_s.gsub(/0x\h+/, ""))
        .to eq(full.configurations.transform_values(&:inspect).to_s.gsub(/0x\h+/, ""))
    end

    it "reports no unsupported configuration" do
      expect(workspace_only.unsupported_configurations).to be_empty
    end
  end

  it "refuses a pack that still has workstation.yml, saying where its content goes" do
    File.write(File.join(pack_dir, "workstation.yml"), "kind: Workstation\n")
    expect { bundle }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      %r{workstation\.yml is no longer read: move .* under host: in \.aethor/local\.yml},
    )
  end

  it "refuses a pack that still has configurations/, saying where its files go" do
    write_configuration("configurations/local.yml")
    expect { bundle }.to raise_error(
      Aethor::Pipeline::Pack::ValidationError,
      %r{configurations is no longer read: move its local\.yml to \.aethor/local\.yml},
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
end
