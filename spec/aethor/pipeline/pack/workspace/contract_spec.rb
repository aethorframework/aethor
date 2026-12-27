# frozen_string_literal: true

require "aethor/pipeline/pack/workspace/validator"

RSpec.describe Aethor::Pipeline::Pack::Workspace::Contract do
  let(:problems) { Aethor::Pipeline::Pack::Workspace::Validator.method(:validate) }

  let(:raw) do
    {
      apiVersion: Aethor::Pipeline::Pack::Workspace::Schema::API_VERSION,
      kind: Aethor::Pipeline::Pack::Workspace::Schema::KIND,
      metadata: { name: "shop" },
      services: { cart: { repository: { remote: "git@github.com:acme/cart.git" } } },
    }
  end

  let(:contract) do
    Data.define(:answers) { def errors(value) = answers.fetch(value, []) }
      .new(answers: { { enabled: "yes" } => ["enabled must be a boolean"] })
  end

  around do |example|
    CommunitySpecHelpers::ExtensionsReset.new.call { example.run }
  end

  context "with the contract of the capabilities" do
    let(:database) do
      { contract: { engine: "postgresql", version: "18" }, module: "postgres", version: "18.6" }
    end

    it "accepts the domain, the policy and the capabilities" do
      contract = { network: { domain: "shop.localhost" }, policy: { lifecycle: "persistent", destroy: "expected" } }
      expect(problems.(raw.merge(contract, capabilities: { database: }))).to eq([])
    end

    it "refuses a version outside the contract's major" do
      expect(problems.(raw.merge(capabilities: { database: database.merge(version: "17.2") })))
        .to eq(["capabilities.database.version 17.2 is outside the contract's major 18"])
    end
  end

  it "refuses a top-level key no extension owns" do
    expect(problems.(raw.merge(docs: { enabled: true })))
      .to include("docs is not a section of workspace.yml; install the extension that owns it, or remove it")
  end

  context "when an extension owns the section" do
    before do
      Aethor::Extensions.register("docs") { |extension| extension.workspace_section(:docs, contract) }
    end

    it "accepts the section" do
      expect(problems.(raw.merge(docs: { enabled: true }))).to eq([])
    end

    it "reports what the extension's contract finds, under the name of the section" do
      expect(problems.(raw.merge(docs: { enabled: "yes" }))).to eq(["docs.enabled must be a boolean"])
    end

    it "still checks the rest of the file" do
      expect(problems.(raw.merge(docs: {}, other: 1))).to include(a_string_matching(/other/))
    end

    it "does not ask for the section" do
      expect(problems.(raw)).to eq([])
    end
  end

  it "refuses a second extension that owns the same section" do
    Aethor::Extensions.register("one") { |extension| extension.workspace_section(:docs, contract) }
    expect { Aethor::Extensions.register("two") { |extension| extension.workspace_section(:docs, contract) } }
      .to raise_error(Aethor::Extensions::Error, /workspace section docs is already registered/)
  end
end
