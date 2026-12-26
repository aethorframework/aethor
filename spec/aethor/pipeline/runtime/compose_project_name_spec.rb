# frozen_string_literal: true

require "fileutils"

require "aethor/pipeline/runtime/compose_project_name"

RSpec.describe Aethor::Pipeline::Runtime::ComposeProjectName do
  include TmpRoot

  let(:compose_path) { File.join(root, "render", "platform.compose.yml") }
  let(:namespace) { Aethor::Pipeline::Pack::Workspace::Namespace }

  before do
    allow(Aethor::Pipeline::Runtime::Discovery).to receive(:default_compose_path).and_return(Pathname(compose_path))
    allow(namespace).to receive(:current).and_return("billing")
  end

  def render(content)
    FileUtils.mkdir_p(File.dirname(compose_path))
    File.write(compose_path, content)
  end

  describe ".for" do
    context "when the platform Compose file was rendered" do
      before do
        render("name: shop\nservices: {}\n")
      end

      it "is the name of the rendered file, not the one workspace.yml has now" do
        expect(described_class.for(compose_path)).to eq("shop")
      end
    end

    context "when the platform Compose file is not rendered yet" do
      it "is metadata.name of workspace.yml" do
        expect(described_class.for(compose_path)).to eq("billing")
      end
    end

    context "when the rendered file has no name" do
      before do
        render("services: {}\n")
      end

      it "is metadata.name of workspace.yml" do
        expect(described_class.for(compose_path)).to eq("billing")
      end
    end

    context "when the rendered file is not valid YAML" do
      before do
        render("name: [shop\n")
      end

      it "is metadata.name of workspace.yml" do
        expect(described_class.for(compose_path)).to eq("billing")
      end
    end

    it "is nil for another Compose file" do
      expect(described_class.for(File.join(root, "other.compose.yml"))).to be_nil
    end

    context "without a product pack" do
      before do
        allow(Aethor::Pipeline::Runtime::Discovery)
          .to receive(:default_compose_path)
          .and_raise(Aethor::Pipeline::Pack::ValidationError, ["product pack missing"])
      end

      it "is nil for a Compose file named outside it" do
        expect(described_class.for(File.join(root, "edge", "compose.yml"))).to be_nil
      end

      it "still needs the pack for the platform Compose file" do
        expect { described_class.for(nil) }.to raise_error(Aethor::Pipeline::Pack::ValidationError)
      end
    end
  end

  describe ".ensure_current!" do
    context "when workspace.yml has the rendered name" do
      before do
        render("name: billing\n")
      end

      it "lets the run go on" do
        expect { described_class.ensure_current! }.not_to raise_error
      end
    end

    context "when workspace.yml was renamed after the render" do
      before do
        render("name: shop\n")
      end

      it "stops the run, naming both names" do
        expect { described_class.ensure_current! }
          .to raise_error(Aethor::Pipeline::Runtime::WorkspaceRenamedError, /changed from shop to billing/)
      end
    end

    context "when nothing is rendered" do
      it "lets the run go on" do
        expect { described_class.ensure_current! }.not_to raise_error
      end
    end
  end
end
