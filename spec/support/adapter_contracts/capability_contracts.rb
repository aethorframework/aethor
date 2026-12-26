# frozen_string_literal: true

# The adapters that serve one capability of the platform (ingress, TLS, discovery...). Each stands for a
# module of the catalog.
RSpec.shared_examples "a capability adapter" do |kind|
  it_behaves_like "an adapter of the kind", kind

  it "stands for a module of the catalog" do
    expect(File).to exist(File.join(REPO_ROOT, "modules", described_class.module_name, "module.yml"))
  end

  it "has a display name" do
    expect(described_class.display_name).to be_a(String).and(satisfy { |name| !name.empty? })
  end

  it "gives a port only when the ingress routes to it" do
    expect(!described_class.routed? || described_class.port.is_a?(Integer)).to be(true)
  end

  it "names both credential keys, or none" do
    expect(described_class.credentials.nil? || described_class.credentials.keys == %i[user password]).to be(true)
  end
end

RSpec.shared_examples "an ingress adapter" do
  it_behaves_like "a capability adapter", :ingress

  it "renders an ingress plan into the Compose document" do
    compose = { services: { billing: {} } }
    networking = Aethor::Pipeline::Networking
    route = networking::IngressPlan::Route.new(service_key: :billing, host: "billing.test", port: 3000)
    plan = networking::IngressPlan.for("ingress", routes: [route])
    expect(described_class.render(compose, plan)).to be(compose)
  end
end
