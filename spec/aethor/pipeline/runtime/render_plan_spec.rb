# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Runtime::RenderPlan do
  describe "presets" do
    it "AUTO leaves refresh unset with TLS provisioning" do
      expect(described_class::AUTO).to have_attributes(refresh: nil, provision_tls: true, install_ca: false)
    end

    it "FORCED always refreshes" do
      expect(described_class::FORCED).to have_attributes(refresh: true, provision_tls: true, install_ca: false)
    end

    it "RENDERED never refreshes" do
      expect(described_class::RENDERED).to have_attributes(refresh: false, provision_tls: true, install_ca: false)
    end

    it "WITHOUT_TLS skips TLS" do
      expect(described_class::WITHOUT_TLS).to have_attributes(refresh: nil, provision_tls: false, install_ca: false)
    end
  end

  describe ".build" do
    it "enables TLS provisioning and keeps the given flags" do
      plan = described_class.build(refresh: true, install_ca: true)
      expect(plan).to have_attributes(refresh: true, provision_tls: true, install_ca: true)
    end
  end

  describe "#refresh?" do
    it "auto-refreshes only up and build when refresh is nil" do
      auto = described_class::AUTO
      expect(%i[up build down stop restart purge].map { |action| auto.refresh?(action) })
        .to eq([true, true, false, false, false, false])
    end

    it "accepts string actions" do
      expect(described_class::AUTO.refresh?("up")).to be(true)
    end

    it "forces refresh for every action when true" do
      expect(described_class::FORCED.refresh?(:down)).to be(true)
    end

    it "never refreshes when false, even for up" do
      expect(described_class::RENDERED.refresh?(:up)).to be(false)
    end
  end

  describe "#tls_mode and #render_args" do
    it "is :skip without TLS" do
      expect(described_class::WITHOUT_TLS).to have_attributes(tls_mode: :skip, render_args: { tls: :skip })
    end

    it "is :provision with TLS and no CA install" do
      expect(described_class::AUTO).to have_attributes(tls_mode: :provision, render_args: { tls: :provision })
    end

    it "is :trust when the CA is installed" do
      plan = described_class.build(refresh: nil, install_ca: true)
      expect(plan).to have_attributes(tls_mode: :trust, render_args: { tls: :trust })
    end
  end

  describe Aethor::Pipeline::Runtime::ExecuteOptions do
    let(:artifacts) { spy_class.new }

    let(:spy_class) do
      Class.new do
        attr_reader :calls

        def initialize
          @calls = []
        end

        def ensure!(**kwargs)
          calls << [:ensure!, kwargs]
          :ensured
        end

        def refresh!(**kwargs)
          calls << [:refresh!, kwargs]
          :refreshed
        end
      end
    end

    describe "defaults" do
      it "keeps volumes and uses the AUTO plan" do
        expect(described_class.new).to have_attributes(
          artifact_path: nil,
          volumes: :keep,
          plan: Aethor::Pipeline::Runtime::RenderPlan::AUTO,
        )
      end
    end

    describe "#prepare" do
      let(:options) { described_class.new(artifact_path: "a.yml") }

      it "ensures the artifact when the plan does not refresh the action" do
        expect(options.prepare(:down, artifacts)).to eq(:ensured)
      end

      it "records the ensure call with the artifact path" do
        options.prepare(:down, artifacts)
        expect(artifacts.calls).to eq([[:ensure!, { artifact_path: "a.yml" }]])
      end

      it "refreshes with the plan when the action refreshes" do
        expect(options.prepare(:up, artifacts)).to eq(:refreshed)
      end

      it "records the refresh call with the artifact path and plan" do
        options.prepare(:up, artifacts)
        expect(artifacts.calls)
          .to eq([[:refresh!, { artifact_path: "a.yml", plan: Aethor::Pipeline::Runtime::RenderPlan::AUTO }]])
      end
    end

    describe "#request" do
      it "builds an ExecuteRequest carrying volumes" do
        request = described_class.new(volumes: :remove).request(action: "purge", services: "web", path: "p.yml")
        expect(request)
          .to be_a(Aethor::Pipeline::Runtime::ExecuteRequest)
          .and have_attributes(action: :purge, services: ["web"], artifact_path: "p.yml", volumes: :remove)
      end
    end
  end
end
