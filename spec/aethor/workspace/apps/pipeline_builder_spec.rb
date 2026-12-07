# frozen_string_literal: true

require "tmpdir"
require "aethor/workspace/apps/pipeline_builder"

RSpec.describe Aethor::Workspace::Apps::PipelineBuilder do
  let(:path) { Dir.mktmpdir("pipeline-builder-") }
  let(:registry) { Aethor::Workspace::Apps::Registry }
  let(:capability) { Class.new.tap { |klass| klass.define_singleton_method(:applicable?) { |*, **| true } } }

  after do
    FileUtils.remove_entry(path)
  end

  context "when the repository has no .aethor/init.yml" do
    before do
      allow(registry).to receive(:capabilities_for).with(:rails).and_return([capability])
    end

    it "builds the capabilities of its type as they are" do
      expect(described_class.build(path:, project_type: :rails)).to eq([capability])
    end
  end

  context "when an unknown repository has bin/setup and no .aethor/init.yml" do
    before do
      FileUtils.mkdir_p(File.join(path, "bin"))
      File.write(File.join(path, "bin", "setup"), "#!/bin/sh\n")
    end

    it "runs only bin/setup" do
      expect(described_class.build(path:, project_type: :unknown).map(&:id)).to eq([:app_boot])
    end
  end

  context "when an unknown repository has neither" do
    it "builds nothing" do
      expect(described_class.build(path:, project_type: :unknown)).to be_empty
    end
  end
end
