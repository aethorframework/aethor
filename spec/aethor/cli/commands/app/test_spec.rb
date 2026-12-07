# frozen_string_literal: true

RSpec.describe Aethor::Cli::Commands::App::Test do
  let(:repos) do
    %w[cart orders].map do |name|
      Aethor::Config::Entries::Repository.new(alias: name, remote: "git@github.com:acme/#{name}.git", root: "/work")
    end
  end

  def rspec_interactor = Aethor::Interactors::Commands::App::Test

  def resolver = Aethor::Workspace::Apps::AppResolver

  before do
    allow(rspec_interactor).to receive(:call).and_return(Interactor::Context.new)
    allow(resolver).to receive(:known?) { |name| %w[cart orders].include?(name) }
    allow(resolver).to receive(:resolve_one) { |application: nil| [:ok, application || "cart"] }
    allow(Aethor::Workspace::Repositories::RepositoryCatalog).to receive(:present_entries).and_return(repos)
  end

  it "passes RSpec arguments after the application name" do
    described_class.start(%w[test orders --fail-fast spec/models])
    expect(rspec_interactor)
      .to have_received(:call)
      .with(hash_including(service: "orders", rspec_args: %w[--fail-fast spec/models], checkout_path: "/work/orders"))
  end

  it "treats a spec path as an RSpec argument" do
    described_class.start(%w[test spec/models/user_spec.rb])
    expect(rspec_interactor)
      .to have_received(:call)
      .with(hash_including(service: "cart", rspec_args: %w[spec/models/user_spec.rb]))
  end
end
