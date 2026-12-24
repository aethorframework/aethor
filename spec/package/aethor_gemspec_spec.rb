# frozen_string_literal: true

require "rubygems"

RSpec.describe Aethor do
  describe "aethor.gemspec" do
    subject(:spec) { Gem::Specification.load(File.join(REPO_ROOT, "aethor.gemspec")) }

    let(:manifest) { File.read(File.join(REPO_ROOT, "MANIFEST")).split("\n").reject(&:empty?) }
    let(:runtime_names) { spec.runtime_dependencies.map(&:name) }

    let(:allowed_runtime) do
      %w[aethor-cli-kit aethor-design-system dry-validation i18n interactor json_schemer thor tsort tty-prompt]
    end

    describe "Community package metadata" do
      it { expect(spec.name).to eq("aethor") }
      it { expect(spec.version.to_s).to eq(Aethor::VERSION) }
      it { expect(spec.executables).to eq(["aethor"]) }
      it { expect(spec.require_paths).to include("lib", "vendor") }
      it { expect(spec.metadata["aethor_boot"]).to eq("aethor/boot/community") }
    end

    describe "the audited MANIFEST as spec.files" do
      it "exists in the repo" do
        expect(File).to exist(File.join(REPO_ROOT, "MANIFEST"))
      end

      it "equals spec.files" do
        expect(spec.files).to eq(manifest)
      end

      it "includes the executable and boot files" do
        expect(spec.files)
          .to include("bin/aethor", "lib/aethor/boot/community.rb", "lib/aethor/extensions.rb")
      end

      it "includes module assets" do
        expect(spec.files.grep(%r{\Amodules/})).not_to be_empty
      end
    end

    describe "required asset families" do
      it { expect(spec.files.grep(%r{\Amodules/}).any?).to be(true) }
      it { expect(spec.files.grep(%r{\Acompose/}).any?).to be(true) }
      it { expect(spec.files.grep(%r{\Aconfig/locales/}).any?).to be(true) }
      it { expect(spec.files.grep(%r{\Aconfig/host_os/}).any?).to be(true) }
      it { expect(spec.files).to include("vendor/interactor/flow.rb") }
      it { expect(spec.files).to include(".ruby-version") }
    end

    describe "the Community runtime allowlist" do
      it "declares exactly the allowed runtime dependencies" do
        expect(runtime_names.sort).to eq(allowed_runtime.sort)
      end
    end

    describe "package boundaries" do
      it { expect(spec.files).not_to include("lib/aethor.rb") }
      it { expect(spec.files.grep(%r{\Aspec/})).to be_empty }
    end
  end
end
