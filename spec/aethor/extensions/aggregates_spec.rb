# frozen_string_literal: true

require "aethor/extensions/aggregates"

RSpec.describe Aethor::Extensions::Aggregates do
  subject(:holder) do
    extensions = [first, second]
    Class.new do
      include Aethor::Extensions::Aggregates

      define_method(:initialize) { @extensions = extensions }
    end.new
  end

  let(:first) { Data.define(*lists).new(*lists.map { |list| [:"#{list}_one"] }) }
  let(:second) { Data.define(*lists).new(*lists.map { |list| [:"#{list}_two"] }) }

  let(:lists) do
    %i[
      commands_paths
      doctor_check_classes
      locale_globs
      pack_file_names
      static_site_providers
      portal_providers
      stack_listeners
      configuration_kinds
    ]
  end

  %i[
    commands_paths
    doctor_check_classes
    locale_globs
    pack_file_names
    static_site_providers
    portal_providers
    stack_listeners
    configuration_kinds
  ].each do |list|
    it "joins the #{list} of every extension in order" do
      expect(holder.public_send(list)).to eq([:"#{list}_one", :"#{list}_two"])
    end
  end

  describe "#targets" do
    let(:first) { Data.define(:target_list).new(%i[edge]) }
    let(:second) { Data.define(:target_list).new(%i[docs]) }

    it "joins the targets of every extension in order" do
      expect(holder.targets).to eq(%i[edge docs])
    end
  end

  describe "#host_access_providers" do
    let(:first) { Data.define(:host_access_providers).new(%i[forward]) }
    let(:second) { Data.define(:host_access_providers).new(%i[tunnel]) }

    it "joins the providers of every extension in order" do
      expect(holder.host_access_providers).to eq(%i[forward tunnel])
    end
  end

  describe "#ingress_networks" do
    let(:first) { Data.define(:ingress_network_names).new(%w[aethor-edge shared]) }
    let(:second) { Data.define(:ingress_network_names).new(%w[shared other]) }

    it "names each network once, in order" do
      expect(holder.ingress_networks).to eq(%w[aethor-edge shared other])
    end
  end

  describe "#ingress_tcp_kinds" do
    let(:first) { Data.define(:ingress_tcp_list).new(%i[database cache]) }
    let(:second) { Data.define(:ingress_tcp_list).new(%i[database queue]) }

    it "names each kind once, in order" do
      expect(holder.ingress_tcp_kinds).to eq(%i[database cache queue])
    end
  end
end
