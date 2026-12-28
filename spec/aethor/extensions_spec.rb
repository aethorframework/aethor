# frozen_string_literal: true

RSpec.describe Aethor::Extensions do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:discovery) { -> { [] } }

  around do |example|
    reset.call { example.run }
  end

  describe ".register" do
    it "contributes the extension locales" do
      described_class.register("sample") { |extension| extension.locales("a") }
      expect(described_class.locale_globs).to eq(["a"])
    end

    it "yields an extension named after the gem" do
      yielded = nil
      described_class.register("sample") { |extension| yielded = extension }
      expect(yielded.name).to eq("sample")
    end

    it "requires a block" do
      expect { described_class.register("sample") }
        .to raise_error(described_class::Error, /needs a registration block/)
    end

    it "refuses a duplicate name" do
      described_class.register("sample") { |_extension| nil }
      expect { described_class.register("sample") { |_extension| nil } }
        .to raise_error(described_class::Error, /already registered/)
    end

    it "refuses registration after load!" do
      described_class.load!(discovery:)
      expect { described_class.register("late") { |_extension| nil } }
        .to raise_error(described_class::Error, /after loading/)
    end
  end

  describe ".load!" do
    let(:log) { [] }
    let(:recorder) { Struct.new(:log, :tag) { def require_extension = log << tag } }

    it "seals the registry" do
      described_class.load!(discovery:)
      expect { described_class.register("late") { |_extension| nil } }.to raise_error(described_class::Error)
    end

    it "requires candidates in the order discovery returns them" do
      described_class.load!(discovery: -> { [recorder.new(log, :first), recorder.new(log, :second)] })
      expect(log).to eq(%i[first second])
    end

    it "does nothing the second time" do
      described_class.load!(discovery:)
      expect { described_class.load!(discovery: -> { raise "not called" }) }.not_to raise_error
    end

    it "keeps extensions registered before load!" do
      described_class.register("sample") { |extension| extension.policy(:installation_binding, false) }
      described_class.load!(discovery:)
      expect(described_class.policy(:installation_binding)).to be(false)
    end
  end

  describe "aggregates" do
    before do
      described_class.register("one") do |extension|
        extension.commands_path("/one/commands")
        extension.doctor_checks(String)
        extension.locales("/one/*.yml")
      end
      described_class.register("two") do |extension|
        extension.commands_path("/two/commands")
        extension.doctor_checks(Integer)
        extension.locales("/two/*.yml")
      end
    end

    it "lists command paths in registration order" do
      expect(described_class.commands_paths).to eq(%w[/one/commands /two/commands])
    end

    it "lists doctor checks in registration order" do
      expect(described_class.doctor_check_classes).to eq([String, Integer])
    end

    it "lists packages without duplicates" do
      described_class.register("three") { |extension| extension.packages("shared", "own") }
      described_class.register("four") { |extension| extension.packages("shared") }
      expect(described_class.packages).to eq(%w[shared own])
    end

    it "lists locale globs in registration order" do
      expect(described_class.locale_globs).to eq(["/one/*.yml", "/two/*.yml"])
    end

    it "lists the pack files of the extensions" do
      described_class.register("six") { |extension| extension.pack_files("api.yml") }
      expect(described_class.pack_file_names).to eq(["api.yml"])
    end

    it "lists static site providers in registration order" do
      provider = Class.new { def entries(product_root:) = [product_root] }.new
      described_class.register("five") { |extension| extension.static_sites(provider) }
      expect(described_class.static_site_providers).to eq([provider])
    end

    it "lists the ingress TCP kinds without duplicates" do
      described_class.register("seven") { |extension| extension.ingress_tcp(:database, :cache) }
      described_class.register("eight") { |extension| extension.ingress_tcp(:database) }
      expect(described_class.ingress_tcp_kinds).to eq(%i[database cache])
    end
  end

  describe ".target" do
    let(:target) { Struct.new(:name, :report).new("docs", nil) }

    before do
      described_class.register("sample") { |extension| extension.target(target) }
    end

    it "finds a target by its name" do
      expect(described_class.target("docs")).to be(target)
    end

    it "finds none for another name" do
      expect(described_class.target("edge")).to be_nil
    end
  end

  describe ".host_access_endpoint" do
    let(:silent) { Class.new { def endpoint(_name) = nil }.new }
    let(:forward) { Class.new { def endpoint(name) = { command: "aethor forward #{name}" } }.new }

    it "is nil with no provider" do
      expect(described_class.host_access_endpoint("postgres")).to be_nil
    end

    it "takes the first provider that knows it" do
      providers = [silent, forward]
      described_class.register("sample") { |extension| providers.each { |each| extension.host_access(each) } }
      expect(described_class.host_access_endpoint("postgres")).to eq(command: "aethor forward postgres")
    end
  end

  describe ".portal_url" do
    let(:silent) { Class.new { def url(**) = nil }.new }
    let(:console) { Class.new { def url(domain:) = "https://console.#{domain}" }.new }

    it "is nil with no provider, without asking for the domain" do
      expect(described_class.portal_url { raise "asked" }).to be_nil
    end

    it "takes the first provider that has a portal" do
      providers = [silent, console]
      described_class.register("sample") { |extension| providers.each { |each| extension.portal(each) } }
      expect(described_class.portal_url { "acme.localhost" }).to eq("https://console.acme.localhost")
    end
  end

  describe ".policy" do
    it "defaults installation_binding to true" do
      expect(described_class.policy(:installation_binding)).to be(true)
    end

    it "uses the registered override" do
      described_class.register("sample") { |extension| extension.policy(:installation_binding, false) }
      expect(described_class.policy(:installation_binding)).to be(false)
    end

    it "refuses an unknown policy name" do
      expect { described_class.policy(:unknown) }.to raise_error(described_class::Error, /unknown policy/)
    end
  end
end
