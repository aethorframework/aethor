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

  describe "a card as the model lists it" do
    def view(name)
      workspace_apps = Aethor::Pipeline::Rendering::WorkspaceApps
      card(name).to_view(copy: workspace_apps::AppsPortal::Page::Copy, logo: workspace_apps::PortalLogo)
    end

    it "names its kind after its capability" do
      expect(view("postgres").fetch(:kind)).to eq("database")
    end

    it "gives it the icon of its kind" do
      expect(view("redis").fetch(:icon)).to eq("bolt")
    end

    it "gives it the address it opens as its url" do
      expect(view("traefik").fetch(:url)).to eq("https://traefik.sample.localhost")
    end

    it "gives it no url when it opens nothing" do
      expect(view("redis").fetch(:url)).to be_nil
    end

    it "says the command its health check runs" do
      expect(view("redis").fetch(:check)).to eq("redis-cli ping")
    end

    it "says the route its health check asks, for a check over HTTP" do
      expect(view("traefik").fetch(:check)).to eq("GET /ping")
    end

    it "lists its health check as a detail" do
      expect(view("redis").fetch(:details)).to eq([["Health check", "redis-cli ping"]])
    end

    it "gives a running adapter the Compose service the verbs take" do
      expect(view("postgres").fetch(:lifecycle)).to eq(service: "postgres", unmanaged: nil)
    end

    it "says an adapter whose module runs no container has no service" do
      expect(view("mkcert").fetch(:lifecycle)).to eq(service: nil, unmanaged: :no_container)
    end

    it "says a capability no adapter provides is not provided" do
      expect(view("grafana").fetch(:lifecycle)).to eq(service: nil, unmanaged: :not_provided)
    end

    it "gives a capability no adapter provides its kind and icon as well" do
      expect(view("grafana")).to include(kind: "dashboards", icon: "grid", url: nil)
    end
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
