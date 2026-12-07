# frozen_string_literal: true

RSpec.describe Aethor::Adapters::Capabilities::Messaging::Rabbitmq do
  it_behaves_like "a capability adapter", :messaging

  it { expect(described_class.display_name).to eq("RabbitMQ") }
  it { expect(described_class.credentials).to eq(user: "RABBITMQ_DEFAULT_USER", password: "RABBITMQ_DEFAULT_PASS") }
end
