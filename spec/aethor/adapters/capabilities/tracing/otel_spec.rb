# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Tracing::Otel do
  it_behaves_like "a capability adapter", :tracing

  it { expect(described_class.display_name).to eq("OpenTelemetry") }
  it { expect(described_class.service_environment).to include("OTEL_EXPORTER_OTLP_ENDPOINT" => "http://otel:4318") }
  it { expect(described_class.service_name_environment("cart")).to eq("OTEL_SERVICE_NAME" => "cart") }

  it "forwards traces to its backend" do
    expect(described_class.config.dig(:exporters, :otlp, :endpoint)).to eq("jaeger:4317")
  end
end
