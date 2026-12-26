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

  context "with the local.yml of an earlier release" do
    let(:example) { Aethor::Pipeline::Pack::LocalSource.raw(root) }

    before do
      example
      make_legacy_pack
    end

    it "reads the same local configuration as the example pack" do
      expect(Aethor::Pipeline::Pack::LocalSource.raw(root)).to eq(example)
    end

    it "reports no unsupported configuration" do
      expect(bundle.unsupported_configurations).to be_empty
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

  context "with the minimal profile of an earlier release's local.yml as a variant" do
    include_context "with a contract pack"

    let(:today) { render_compose }

    def render_compose
      Aethor::Pipeline::ProductRoot.allow_temp_root do
        Aethor::Pipeline::ProductRoot.with_explicit(root) do
          Aethor::Pipeline::Rendering::Engine.render_defaults(tls: :skip).content
        end
      end
    end

    before do
      make_legacy_pack
      select_profile("minimal")
      today
      restore_example_pack
    end

    it "renders the same Compose file" do
      expect(render_compose).to eq(today)
    end

    context "when the selected variant turns off what a service relies on" do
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
end
