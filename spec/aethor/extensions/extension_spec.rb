# frozen_string_literal: true

RSpec.describe Aethor::Extensions::Extension do
  subject(:extension) { described_class.new("sample") }

  describe "#commands_path" do
    it "records the expanded directory" do
      extension.commands_path("/some/dir/../commands")
      expect(extension.commands_paths).to eq(["/some/commands"])
    end
  end

  describe "#doctor_checks" do
    it "records every class" do
      extension.doctor_checks(String, Integer)
      expect(extension.doctor_check_classes).to eq([String, Integer])
    end
  end

  describe "#packages" do
    it "records the gem names" do
      extension.packages("sample-a", :"sample-b")
      expect(extension.package_names).to eq(%w[sample-a sample-b])
    end

    it "refuses a blank name" do
      expect { extension.packages(" ") }.to raise_error(Aethor::Extensions::Error, /must not be blank/)
    end

    it "freezes the names with the extension" do
      extension.packages("sample-a")
      expect(extension.finish.package_names).to be_frozen
    end
  end

  describe "#pack_files" do
    it "records the names" do
      extension.pack_files("api.yml", :"other-file.yml")
      expect(extension.pack_file_names).to eq(%w[api.yml other-file.yml])
    end

    it "refuses a name aethor owns" do
      expect { extension.pack_files("local.yml") }.to raise_error(Aethor::Extensions::Error, /owned by aethor/)
    end

    it "freezes the names with the extension" do
      extension.pack_files("api.yml")
      expect(extension.finish.pack_file_names).to be_frozen
    end
  end

  describe "#static_sites" do
    let(:provider) { Class.new { def entries(product_root:) = [product_root] }.new }

    it "records the provider" do
      extension.static_sites(provider)
      expect(extension.static_site_providers).to eq([provider])
    end

    it "refuses a provider that does not answer entries" do
      expect { extension.static_sites(Object.new) }.to raise_error(Aethor::Extensions::Error, /must respond to entries/)
    end

    it "freezes the providers with the extension" do
      extension.static_sites(provider)
      expect(extension.finish.static_site_providers).to be_frozen
    end
  end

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
        .to raise_error(Aethor::Extensions::Error, /must respond to starting, started or stopped/)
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

  describe "#locales" do
    it "records every glob" do
      extension.locales("/a/*.yml", "/b/*.yml")
      expect(extension.locale_globs).to eq(%w[/a/*.yml /b/*.yml])
    end
  end

  describe "#configuration_kind" do
    it "records the kind" do
      extension.configuration_kind(**FakeConfigurationKind.attributes)
      expect(extension.configuration_kinds.map(&:name)).to eq([:fake])
    end

    it "refuses invalid attributes" do
      expect { extension.configuration_kind(**FakeConfigurationKind.attributes(directory: "")) }
        .to raise_error(Aethor::Extensions::Error, /directory is invalid/)
    end
  end

  describe "#adapters" do
    it "records the adapter class" do
      extension.adapters(:provider, String)
      expect(extension.adapter_registrations).to eq([[:provider, String]])
    end

    it "refuses an unknown adapter kind" do
      expect { extension.adapters(:other, String) }.to raise_error(Aethor::Extensions::Error, /unknown adapter kind/)
    end
  end

  describe "#policy" do
    it "records the override" do
      extension.policy(:installation_binding, false)
      expect(extension.policies).to eq(installation_binding: false)
    end

    it "refuses an unknown name" do
      expect { extension.policy(:other, true) }.to raise_error(Aethor::Extensions::Error, /unknown policy/)
    end

    it "refuses a value that is not a boolean" do
      expect { extension.policy(:installation_binding, "no") }
        .to raise_error(Aethor::Extensions::Error, /true or false/)
    end
  end

  describe "#finish" do
    it "freezes the extension" do
      expect(extension.finish).to be_frozen
    end

    it "freezes the contributed lists" do
      extension.commands_path("/x")
      expect(extension.finish.commands_paths).to be_frozen
    end
  end
end
