# frozen_string_literal: true

require "aethor/pipeline/pack/migration"

RSpec.describe Aethor::Pipeline::Pack::Migration::AppRename do
  include TmpRoot

  subject(:rename) { described_class.new(path: root) }

  let(:manifest) { File.join(root, "aethor.yml") }

  def write_manifest(build_line)
    File.write(manifest, <<~YAML)
      apiVersion: aethorframework.org/v1
      kind: Service
      metadata:
        name: cart
      spec:
        runtime: rails
        build:
          #{build_line}
    YAML
  end

  context "with the build key of an earlier release" do
    before do
      write_manifest("dockerfile: Dockerfile.dev # the dev image")
    end

    it "names the change" do
      expect(rename.steps.map { |step| [step.action, File.basename(step.file), step.detail] })
        .to eq([[:update, "aethor.yml", "spec.build.file"]])
    end

    it "renames the key, keeping its value and comment" do
      rename.apply!
      expect(File.read(manifest)).to include("    file: Dockerfile.dev # the dev image\n")
    end
  end

  context "with the key of this release" do
    before do
      write_manifest("file: Dockerfile.dev")
    end

    it "has nothing to rename" do
      expect(rename.steps).to be_empty
    end
  end

  context "without aethor.yml" do
    it "has nothing to rename" do
      expect(rename.steps).to be_empty
    end
  end
end
