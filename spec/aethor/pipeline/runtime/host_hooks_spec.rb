# frozen_string_literal: true

require "aethor/pipeline/runtime/adapter"
require "aethor/pipeline/runtime/result"

RSpec.describe Aethor::Pipeline::Runtime::HostHooks do
  let(:runtime) do
    Class.new(Aethor::Pipeline::Runtime::Adapter) do
      class << self
        def runtime_id = :sample

        def availability = Aethor::Pipeline::Runtime::AvailabilityResult.ok
      end
    end
  end

  describe "#config_hashes" do
    it "cannot say the hashes of a Compose file, so drift is not checked" do
      expect(runtime.config_hashes("/w/render/compose.yml")).to be_nil
    end
  end

  describe "#config_hash_label" do
    it "has no label for the hash of a container" do
      expect(runtime.config_hash_label).to be_nil
    end
  end

  describe "#engine" do
    subject(:engine) { runtime.engine }

    it "reports the runtime as ready when it answers" do
      expect(engine.ensure_engine(start: true).status).to eq(:ok)
    end

    it "never asks to start it" do
      expect(engine).to have_attributes(consent_needed?: false, start_question: nil, unattended_start?: false)
    end

    it "has no socket guidance" do
      expect(engine.socket_guidance).to be_nil
    end
  end

  describe "the defaults" do
    it "prunes nothing" do
      expect([runtime.prune_build_cache, runtime.prune_build_history]).to eq(%i[skipped skipped])
    end

    it "reads the Compose specification's file names" do
      expect(runtime.compose_files).to eq(%w[compose.yaml compose.yml])
    end

    it "names no registry and no socket" do
      expect([runtime.image_registry, runtime.socket]).to eq([nil, nil])
    end

    it "names the runtime after its id" do
      expect(runtime.display_name).to eq("Sample")
    end
  end
end
