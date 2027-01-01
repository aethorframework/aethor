# frozen_string_literal: true

require "aethor/pipeline/runtime/render_inputs"

RSpec.describe Aethor::Pipeline::Runtime::RenderInputs do
  include TmpRoot

  let(:render) { Pathname(root).join("render") }
  let(:artifact) { render.join("compose.yml") }
  let(:host_file) { Aethor::Config::HostFile.new(path: File.join(root, "host.yml")) }
  let(:checkout) { File.join(root, "cart") }
  let(:entry) { Struct.new(:name, :absolute_path).new("cart", checkout) }

  before do
    render.mkpath
    RenderFiles.write(Aethor::Pipeline::Pack::Paths.workspace_path(root), "metadata: { name: shop }\n")
    RenderFiles.write(File.join(checkout, "aethor.yml"), "spec: {}\n")
    allow(Aethor::Config::HostFile).to receive(:default).and_return(host_file)
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_return([entry])
  end

  describe ".changed" do
    context "with a record of the render" do
      before do
        described_class.record(artifact, root)
      end

      it "finds nothing while every input is the same" do
        expect(described_class.changed(artifact, root)).to eq([])
      end

      it "names workspace.yml when it moved" do
        RenderFiles.write(Aethor::Pipeline::Pack::Paths.workspace_path(root), "metadata: { name: shop2 }\n")
        expect(described_class.changed(artifact, root)).to eq([".aethor/workspace.yml"])
      end

      it "names the aethor.yml of a service by the service" do
        RenderFiles.write(File.join(checkout, "aethor.yml"), "spec: { port: 4000 }\n")
        expect(described_class.changed(artifact, root)).to eq(["cart/aethor.yml"])
      end

      it "names host.yml once it is written" do
        RenderFiles.write(host_file.path, "network: {}\n")
        expect(described_class.changed(artifact, root)).to eq(["host.yml"])
      end

      it "names a variant that was added" do
        RenderFiles.write(File.join(Aethor::Pipeline::Pack::Paths.profiles_dir(root), "lean.yml"), "capabilities: {}\n")
        expect(described_class.changed(artifact, root)).to eq([".aethor/profiles/lean.yml"])
      end

      it "names the gems when aethor is another version" do
        stub_const("Aethor::VERSION", "99.0.0")
        expect(described_class.changed(artifact, root)).to eq(["gems"])
      end
    end

    context "without a record, as a render of an earlier aethor" do
      it "says nothing is behind" do
        expect(described_class.changed(artifact, root)).to eq([])
      end
    end
  end

  describe ".record" do
    it "writes the record beside the Compose file" do
      described_class.record(artifact, root)
      expect(JSON.parse(render.join("render-inputs.json").read)).to include(".aethor/workspace.yml", "gems")
    end

    it "never fails the render" do
      allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:entries).and_raise(Errno::ENOENT)
      expect { described_class.record(artifact, root) }.not_to raise_error
    end
  end

  describe ".current" do
    it "marks an input that is not there" do
      expect(described_class.current(root).fetch("aethor.lock")).to eq("absent")
    end

    it "says aethor's version among the gems" do
      expect(described_class.current(root).fetch("gems")).to start_with("aethor #{Aethor::VERSION}")
    end
  end
end
