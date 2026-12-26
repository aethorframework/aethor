# frozen_string_literal: true

require "aethor/boot/community"

RSpec.describe Aethor::Pipeline::Rendering::WorkspaceApps::PortalCapabilities do
  subject(:cards) { described_class.for_modules(modules, site, registry:) }

  let(:registry) { Aethor::Pipeline::Modules::Registry.load }
  let(:site) { described_class::Site.new(domain: "sample.localhost", credentials:) }
  let(:credentials) { Struct.new(:user, :password).new("aethor", "s3cret") }
  let(:modules) { %w[mkcert postgres prometheus redis traefik] }

  let(:postgres_fields) do
    {
      "Host name/address" => "postgres.sample.localhost",
      "Port" => "5433",
      "Maintenance database" => "postgres",
      "Username" => "aethor",
      "Password" => "s3cret"
    }
  end

  def card(module_name)
    cards.find { |entry| entry.module_name == module_name }
  end

  it "lists every capability the registry offers" do
    expect(cards.map(&:capability).uniq).to eq(registry.all.flat_map { |doc| doc.capabilities.provides }.uniq.sort)
  end

  it "opens a routed adapter without showing its URL" do
    expect(card("traefik")).to have_attributes(state: :link, href: "https://traefik.sample.localhost", fields: [])
  end

  it "offers the Postgres connection settings to copy, one field each" do
    expect(card("postgres").fields.to_h { |field| [field.label, field.value] }).to eq(postgres_fields)
  end

  context "without shared credentials" do
    let(:credentials) { nil }

    it "leaves the username and password out" do
      expect(card("postgres").fields.map(&:label)).to eq(["Host name/address", "Port", "Maintenance database"])
    end
  end

  context "when the stack publishes no host port" do
    before do
      defaults = Aethor::Extensions::Policies::DEFAULTS
      allow(Aethor::Extensions).to receive(:policy) { |name| name != :host_ports && defaults.fetch(name) }
    end

    it "leaves the port out of the Postgres connection settings" do
      expect(card("postgres").fields.map(&:label)).not_to include("Port")
    end

    context "with an extension that names it at an entry in front of the stacks" do
      before do
        allow(Aethor::Extensions)
          .to receive(:host_access_endpoint)
          .with("postgres")
          .and_return(host: "postgres.sample.localhost", port: 5432, ssl_mode: "require", unknown: "left out")
      end

      it "shows its host, port and SSL mode, then the database and the credentials" do
        expect(card("postgres").fields.map(&:label))
          .to eq(["Host name/address", "Port", "SSL mode", "Maintenance database", "Username", "Password"])
      end

      it "shows the SSL mode the client needs" do
        expect(card("postgres").fields[2].to_h).to eq(label: "SSL mode", value: "require")
      end
    end

    context "with an extension that gives a command to reach it" do
      before do
        allow(Aethor::Extensions)
          .to receive(:host_access_endpoint)
          .with("postgres")
          .and_return(command: "aethor forward postgres")
      end

      it "shows the command in place of the host and the port" do
        expect(card("postgres").fields.first.to_h)
          .to eq(label: "From this host, run", value: "aethor forward postgres")
      end
    end
  end

  it "takes the description of each card from its adapter's manifest" do
    expect(cards.map { |entry| [entry.module_name, entry.description] })
      .to all(satisfy { |name, text| text == registry.find(name).metadata.description })
  end

  it "marks an active adapter with nothing to open as active" do
    expect(card("redis")).to have_attributes(state: :active, href: nil, fields: [])
  end

  it "grays out a capability without an active adapter" do
    expect(card("grafana")).to have_attributes(state: :inactive)
  end

  it "shows one grayed card for a capability whose adapters are all inactive" do
    expect(cards.count { |entry| entry.capability == "tracing" }).to eq(1)
  end

  context "when two adapters of a capability are active" do
    let(:modules) { %w[jaeger otel] }

    it "shows each one" do
      expect(cards.select { |entry| entry.capability == "tracing" }.map(&:state)).to eq(%i[link link])
    end
  end
end
