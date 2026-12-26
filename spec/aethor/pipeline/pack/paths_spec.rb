# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::Paths do
  let(:root) { "/product" }
  let(:segments) { %w[local dev _] }

  describe "state path helpers" do
    it "places apply state under state/apply/<segments>" do
      expect(described_class.apply_state_dir(root, segments)).to eq("/product/.aethor/state/apply/local/dev/_")
    end

    it "places pin state under state/pins/<segments>" do
      expect(described_class.pins_state_dir(root, segments)).to eq("/product/.aethor/state/pins/local/dev/_")
    end

    it "resolves the apply checkpoint file" do
      expect(described_class.apply_checkpoint_path(root, segments))
        .to eq("/product/.aethor/state/apply/local/dev/_/checkpoint.yml")
    end

    it "resolves the pins file" do
      expect(described_class.pins_path(root, segments)).to eq("/product/.aethor/state/pins/local/dev/_/pins.yml")
    end

    it "resolves the pins applied file" do
      expect(described_class.pins_applied_path(root, segments))
        .to eq("/product/.aethor/state/pins/local/dev/_/applied.yml")
    end
  end

  describe ".profiles_dir" do
    it "places the variants under profiles/" do
      expect(described_class.profiles_dir(root)).to eq("/product/.aethor/profiles")
    end
  end

  describe "the packaged defaults" do
    let(:product) { Dir.mktmpdir("aethor-paths") }
    let(:pack) { described_class.pack_dir(product) }

    after do
      FileUtils.remove_entry(product)
    end

    it "places local.yml in the pack" do
      expect(described_class.local_configuration_path(product)).to eq(File.join(pack, "local.yml"))
    end

    it "finds the packaged defaults of the host's choices" do
      expect(YAML.safe_load_file(described_class.example_host_path)["kind"]).to eq("Host")
    end

    it "finds the packaged sample pack" do
      expect(File).to be_file(File.join(described_class.example_root, "workspace.yml"))
    end
  end

  describe ".apply_path_segments" do
    it "uses the nil-instance segment without an instance" do
      expect(described_class.apply_path_segments(configuration: "local", profile: "dev")).to eq(%w[local dev _])
    end

    it "uses a blank instance as nil" do
      expect(described_class.apply_path_segments(configuration: :local, profile: :dev, instance: ""))
        .to eq(%w[local dev _])
    end

    it "appends the instance" do
      expect(described_class.apply_path_segments(configuration: "prod", profile: "p", instance: "i1"))
        .to eq(%w[prod p i1])
    end

    it "is aliased by pins_path_segments" do
      expect(described_class.pins_path_segments(configuration: "prod", profile: "p", instance: "i1"))
        .to eq(%w[prod p i1])
    end
  end
end
