# frozen_string_literal: true

require "aethor/support/yaml_writer"

RSpec.describe Aethor::Support::YamlWriter do
  subject(:writer) { described_class.new(source) }

  let(:source) do
    <<~YAML
      # The workspace.
      metadata:
        name: sample # its containers' name

      services:
        app:
          repository:
            remote: git@github.com:example/app.git
    YAML
  end

  describe "#set" do
    it "replaces a scalar in place, keeping its comment" do
      expect(writer.set(%w[metadata name], "shop").text).to include("  name: shop # its containers' name\n")
    end

    it "adds a missing key at the end of the deepest mapping that exists" do
      expect(writer.set(%w[services app repository branch], "main").text)
        .to end_with("      remote: git@github.com:example/app.git\n      branch: main\n")
    end

    it "adds a missing section after a blank line" do
      expect(writer.set(%w[network domain], "sample.localhost").text)
        .to end_with("git@github.com:example/app.git\n\nnetwork:\n  domain: sample.localhost\n")
    end

    it "writes a mapping key by key" do
      changed = writer.set(%w[metadata], { "name" => "shop", "displayName" => "Shop" })
      expect(YAML.safe_load(changed.text)["metadata"]).to eq("name" => "shop", "displayName" => "Shop")
    end

    it "keeps the comments it does not touch" do
      expect(writer.set(%w[network domain], "sample.localhost").text).to start_with("# The workspace.\n")
    end

    it "leaves the writer it was called on unchanged" do
      writer.set(%w[metadata name], "shop")
      expect(writer.text).to eq(source)
    end

    context "with a flow mapping on the path" do
      let(:source) { "network: {domain: sample.localhost}\n" }

      it "refuses it, naming the key" do
        expect { writer.set(%w[network domain], "other") }
          .to raise_error(described_class::Refused, /\Anetwork holds \{domain: sample\.localhost\}, not a mapping/)
      end
    end

    context "with a list on the path" do
      let(:source) { "services:\n  - app\n" }

      it "refuses it" do
        expect { writer.set(%w[services app], {}) }
          .to raise_error(described_class::Refused, /services\.app is under a list/)
      end
    end

    context "with a mapping where a scalar goes" do
      it "refuses it" do
        expect { writer.set(%w[services app], "other") }
          .to raise_error(described_class::Refused, /is a mapping or a list/)
      end
    end

    context "with an anchor in place of the value" do
      let(:source) { "name: &name sample\n" }

      it "refuses it" do
        expect { writer.set(%w[name], "other") }.to raise_error(described_class::Refused, /name holds &name sample/)
      end
    end

    context "with an empty document" do
      let(:source) { "" }

      it "writes the path" do
        expect(writer.set(%w[network domain], "a.localhost").text).to eq("network:\n  domain: a.localhost\n")
      end
    end
  end

  describe "#rename" do
    let(:source) { "spec:\n  build:\n    dockerfile: Dockerfile.dev # the dev image\n" }

    it "renames the last key, keeping the value and the comment" do
      expect(writer.rename(%w[spec build dockerfile], "file").text)
        .to eq("spec:\n  build:\n    file: Dockerfile.dev # the dev image\n")
    end

    it "leaves a missing path unchanged" do
      expect(writer.rename(%w[spec http port], "listen").text).to eq(source)
    end

    context "when the new name is already beside it" do
      let(:source) { "build:\n  dockerfile: Dockerfile.dev\n  file: Containerfile.dev\n" }

      it "refuses it" do
        expect { writer.rename(%w[build dockerfile], "file") }
          .to raise_error(described_class::Refused, /build\.file is already/)
      end
    end
  end

  describe "#delete" do
    it "removes a scalar with its comment" do
      expect(writer.delete(%w[metadata name]).text).not_to include("name: sample")
    end

    it "removes a mapping with what is under it" do
      expect(writer.delete(%w[services app repository]).text).to end_with("  app:\n")
    end

    it "keeps the comments and the keys around it" do
      expect(writer.delete(%w[metadata name]).text).to start_with("# The workspace.\nmetadata:\n\nservices:\n")
    end

    it "leaves a missing path unchanged" do
      expect(writer.delete(%w[services app branch]).text).to eq(source)
    end

    it "leaves the writer it was called on unchanged" do
      writer.delete(%w[metadata name])
      expect(writer.text).to eq(source)
    end

    context "with a flow mapping as the value" do
      let(:source) { "network: {domain: sample.localhost}\n" }

      it "refuses it, naming the key" do
        expect { writer.delete(%w[network]) }
          .to raise_error(described_class::Refused, /\Anetwork holds \{domain: sample\.localhost\}/)
      end
    end

    context "with a list as the value" do
      let(:source) { "services:\n  - app\n" }

      it "refuses it" do
        expect { writer.delete(%w[services]) }.to raise_error(described_class::Refused, /services is a list/)
      end
    end

    context "with an anchor in place of the value" do
      let(:source) { "name: &name sample\n" }

      it "refuses it" do
        expect { writer.delete(%w[name]) }.to raise_error(described_class::Refused, /name holds &name sample/)
      end
    end
  end

  describe ".update" do
    include TmpRoot

    let(:path) { File.join(root, "workspace.yml") }

    before do
      File.write(path, source)
    end

    it "writes the change" do
      described_class.update(path) { |file| file.set(%w[metadata name], "shop") }
      expect(YAML.safe_load_file(path).dig("metadata", "name")).to eq("shop")
    end

    it "says whether the file changed" do
      expect(described_class.update(path) { |file| file.set(%w[metadata name], "sample") }).to be(false)
    end
  end
end
