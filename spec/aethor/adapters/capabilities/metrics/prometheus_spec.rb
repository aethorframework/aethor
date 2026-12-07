# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Metrics::Prometheus do
  it_behaves_like "a capability adapter", :metrics

  it { expect([described_class.port, described_class.routed?]).to eq([9090, true]) }
  it { expect(described_class.container_config).to eq("/etc/prometheus/prometheus.yml") }

  it "writes one scrape job per target" do
    expect(described_class.scrape_job(name: "cart", address: "cart:3000", path: "/metrics"))
      .to eq(job_name: "cart", static_configs: [{ targets: ["cart:3000"] }], metrics_path: "/metrics")
  end

  it "puts the jobs in its configuration" do
    expect(described_class.config([:job])).to include(scrape_configs: [:job])
  end

  it "describes itself as a datasource" do
    expect(described_class.datasource).to eq(name: "Prometheus", type: "prometheus", url: "http://prometheus:9090")
  end
end
