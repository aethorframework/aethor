# frozen_string_literal: true

require "aethor/workspace/apps/service_manifest/app_files"

RSpec.describe Aethor::Workspace::Apps::ServiceManifest::AppFiles do
  include TmpRoot

  subject(:files) { described_class.read(root) }

  def write(relative, text = "")
    path = File.join(root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  def manifest(build)
    write("aethor.yml", YAML.dump(
      "apiVersion" => "aethorframework.org/v1",
      "kind" => "Service",
      "metadata" => { "name" => "cart" },
      "spec" => { "runtime" => "rails", "build" => build },
    ))
  end

  context "without a development image" do
    it "names Dockerfile.dev" do
      expect(files.build_file).to eq("Dockerfile.dev")
    end
  end

  context "with a Containerfile.dev only" do
    before do
      write("Containerfile.dev")
    end

    it "builds it" do
      expect(files.build_file).to eq("Containerfile.dev")
    end

    it "has no choice to warn about" do
      expect(files.ambiguous).to be_empty
    end
  end

  context "with several development images" do
    before do
      write("dev.containerfile")
      write("Dockerfile.dev")
    end

    it "builds the first of the list" do
      expect(files.build_file).to eq("Dockerfile.dev")
    end

    it "names those it chose between" do
      expect(files.ambiguous).to eq(%w[Dockerfile.dev dev.containerfile])
    end
  end

  context "with the image named in aethor.yml" do
    before do
      write("Dockerfile.dev")
      write("Dockerfile.local")
      manifest("file" => "Dockerfile.local")
    end

    it "builds it" do
      expect(files.build_file).to eq("Dockerfile.local")
    end

    it "has no choice to warn about" do
      expect(files.ambiguous).to be_empty
    end
  end

  context "with the build key of an earlier release in aethor.yml" do
    before do
      manifest("dockerfile" => "Dockerfile.local")
    end

    it "builds the image it names" do
      expect(files.build_file).to eq("Dockerfile.local")
    end

    it "lists the key" do
      expect(files.legacy).to eq(%w[spec.build.dockerfile])
    end
  end
end
