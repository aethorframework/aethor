# frozen_string_literal: true

require "aethor/extensions/stack_declarations"

RSpec.describe Aethor::Extensions::StackDeclarations do
  subject(:extension) { Aethor::Extensions::Extension.new("sample") }

  describe "#target" do
    let(:target) { Struct.new(:name, :report).new("docs", nil) }

    it "records the target" do
      extension.target(target)
      expect(extension.target_list).to eq([target])
    end

    it "refuses a target that is not valid" do
      expect { extension.target(Object.new) }.to raise_error(Aethor::Extensions::Error, /name and report/)
    end

    it "freezes the targets with the extension" do
      extension.target(target)
      expect(extension.finish.target_list).to be_frozen
    end
  end

  describe "#stack_listener" do
    let(:listener) { Class.new { def stopped(event) = event }.new }

    it "records the listener" do
      extension.stack_listener(listener)
      expect(extension.stack_listeners).to eq([listener])
    end

    it "refuses a listener that answers neither hook" do
      expect { extension.stack_listener(Object.new) }
        .to raise_error(Aethor::Extensions::Error, /must respond to starting, started, stopped or changed/)
    end

    it "freezes the listeners with the extension" do
      extension.stack_listener(listener)
      expect(extension.finish.stack_listeners).to be_frozen
    end
  end

  describe "#ingress_networks" do
    it "records the names" do
      extension.ingress_networks("aethor-edge", "shared_net.1")
      expect(extension.ingress_network_names).to eq(%w[aethor-edge shared_net.1])
    end

    it "refuses a name Docker would not take" do
      expect { extension.ingress_networks("-edge", :edge) }
        .to raise_error(Aethor::Extensions::Error, /invalid ingress network names: -edge, edge/)
    end

    it "freezes the names with the extension" do
      extension.ingress_networks("aethor-edge")
      expect(extension.finish.ingress_network_names).to be_frozen
    end
  end

  describe "#ingress_tcp" do
    it "records the kinds" do
      extension.ingress_tcp(:database, :cache)
      expect(extension.ingress_tcp_list).to eq(%i[database cache])
    end

    it "refuses a kind that is not a symbol" do
      expect { extension.ingress_tcp(:database, "cache") }
        .to raise_error(Aethor::Extensions::Error, /ingress TCP kinds must be symbols: cache/)
    end

    it "freezes the kinds with the extension" do
      extension.ingress_tcp(:database)
      expect(extension.finish.ingress_tcp_list).to be_frozen
    end
  end

  describe "#portal" do
    let(:provider) { Class.new { def url(domain:) = "https://console.#{domain}" }.new }

    it "records the provider" do
      extension.portal(provider)
      expect(extension.portal_providers).to eq([provider])
    end

    it "refuses one that does not answer url" do
      expect { extension.portal(Object.new) }.to raise_error(Aethor::Extensions::Error, /must respond to url/)
    end

    it "freezes the providers with the extension" do
      extension.portal(provider)
      expect(extension.finish.portal_providers).to be_frozen
    end
  end

  describe "#host_access" do
    let(:provider) { Class.new { def endpoint(name) = { command: "forward #{name}" } }.new }

    it "records the provider" do
      extension.host_access(provider)
      expect(extension.host_access_providers).to eq([provider])
    end

    it "refuses one that does not answer endpoint" do
      expect { extension.host_access(Object.new) }
        .to raise_error(Aethor::Extensions::Error, /must respond to endpoint/)
    end

    it "freezes the providers with the extension" do
      extension.host_access(provider)
      expect(extension.finish.host_access_providers).to be_frozen
    end
  end
end
