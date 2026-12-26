# frozen_string_literal: true

require "aethor/workspace/apps/contract/contract"

RSpec.describe Aethor::Workspace::Apps::Contract::Contract do
  include TmpRoot

  subject(:result) { described_class.audit(repositories: [repo]).repos.first }

  let(:repo) { Struct.new(:name, :absolute_path, :present?).new("cart", root, true) }

  def write(relative, text = "")
    path = File.join(root, relative)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, text)
  end

  before do
    write("Gemfile", "gem \"rails\"\n")
    write("config/application.rb", "require \"rails\"\n")
    write(".ruby-version", "3.4.1\n")
    write("config/database.yml", "development:\n  url: <%= ENV['DATABASE_URL'] %>\n")
  end

  context "with a development image and no start script" do
    before do
      write("Dockerfile.dev")
    end

    it "meets the contract: the script is the image's concern" do
      expect(result).to be_ready
    end
  end

  context "without a development image" do
    it "names it as missing" do
      expect(result.missing_labels).to eq("Dockerfile.dev")
    end
  end

  context "with several development images" do
    before do
      write("Dockerfile.dev")
      write("Containerfile.dev")
    end

    it "says which it builds" do
      expect(result.advisory_labels).to start_with("Dockerfile.dev, Containerfile.dev: builds Dockerfile.dev")
    end
  end
end
