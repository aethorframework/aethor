# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Dashboards::Grafana do
  let(:metrics) { Aethor::Adapters::Capabilities::Metrics::Prometheus }

  it_behaves_like "a capability adapter", :dashboards

  it { expect(described_class.datasource_file(metrics)).to eq("datasources/prometheus.yml") }
  it { expect(described_class.container_provisioning).to eq("/etc/grafana/provisioning") }

  it "makes the metrics backend its default datasource" do
    source = described_class.datasource_config(metrics.datasource)[:datasources].first
    expect(source).to include(name: "Prometheus", url: "http://prometheus:9090", isDefault: true)
  end
end
