# frozen_string_literal: true

RSpec.describe Aethor do
  describe "community asset roots" do
    let(:modules_root) { Aethor::Pipeline::Modules::Schema::MODULES_ROOT }
    let(:locales_root) { Aethor::Support::Locale::Schema::LOCALES_ROOT }
    let(:host_os_root) { Aethor::Support::HostOs::Catalog::ROOT }
    let(:repo_prefix) { "#{File.realpath(REPO_ROOT)}#{File::SEPARATOR}" }

    context "when resolving modules and locales under the package root" do
      it "has a modules directory" do
        expect(File).to be_directory(modules_root)
      end

      it "has a locales directory" do
        expect(File).to be_directory(locales_root)
      end

      it "has a host OS directory" do
        expect(File).to be_directory(host_os_root)
      end

      it "keeps the modules root inside the repo" do
        expect(File.realpath(modules_root)).to start_with(repo_prefix)
      end

      it "keeps the locales root inside the repo" do
        expect(File.realpath(locales_root)).to start_with(repo_prefix)
      end

      it "keeps the host OS root inside the repo" do
        expect(File.realpath(host_os_root)).to start_with(repo_prefix)
      end

      it "ships module definitions" do
        expect(Dir.glob(File.join(modules_root, "*/module.yml"))).not_to be_empty
      end

      it "ships compose files" do
        expect(Dir.glob(File.join(REPO_ROOT, "compose/*.compose.yml"))).not_to be_empty
      end
    end
  end
end
