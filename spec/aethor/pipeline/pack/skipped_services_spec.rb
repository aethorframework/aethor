# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::SkippedServices do
  include_context "with a seeded pack"

  let(:local_path) { File.join(pack_dir, "local.yml") }

  def skip_in_local(*lines)
    File.write(local_path, "#{File.read(local_path)}#{lines.join("\n")}\n")
  end

  it "skips nothing by default" do
    expect(described_class.names(root)).to be_empty
  end

  it "reads services.skip from local.yml" do
    skip_in_local("services:", "  skip: [app, pay]")
    expect(described_class.names(root)).to eq(%w[app pay])
  end

  it "reads nothing from a local.yml it cannot parse" do
    File.write(local_path, "services: [unclosed\n")
    expect(described_class.names(root)).to be_empty
  end

  it "is accepted by the local configuration contract" do
    skip_in_local("services:", "  skip: [pay]")
    expect { Aethor::Pipeline::Pack::Loader.load(root) }.not_to raise_error
  end

  it "is refused by the local configuration contract when it is not a list of names" do
    skip_in_local("services:", "  skip: pay")
    expect { Aethor::Pipeline::Pack::Loader.load(root) }.to raise_error(Aethor::Pipeline::Pack::ValidationError)
  end

  it "leaves the skipped services out of the workspace the pack loads" do
    skip_in_local("services:", "  skip: [app]")
    expect(Aethor::Pipeline::Pack::Loader.load(root).workspace.services).to be_empty
  end
end
