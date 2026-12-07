# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::Workspace::Remove do
  def remove = Aethor::Interactors::Commands::Workspace::Remove

  before do
    allow(remove).to receive(:call).and_return(Interactor::Context.new)
  end

  it "removes the service it is given" do
    described_class.start(%w[remove pay])
    expect(remove).to have_received(:call).with(hash_including(name: "pay"))
  end

  it "keeps the clone by default" do
    described_class.start(%w[remove pay])
    expect(remove).to have_received(:call).with(hash_including(options: hash_including("delete" => false)))
  end

  it "passes --delete and --yes through the options" do
    described_class.start(%w[remove pay --delete --yes])
    expect(remove)
      .to have_received(:call)
      .with(hash_including(options: hash_including("delete" => true, "yes" => true)))
  end
end
