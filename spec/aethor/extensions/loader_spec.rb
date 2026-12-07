# frozen_string_literal: true

RSpec.describe Aethor::Extensions::Loader do
  let(:registry) { Aethor::Extensions::Registry.new }
  let(:log) { [] }
  let(:recorder) { Struct.new(:log, :tag) { def require_extension = log << tag } }

  it "requires each candidate in order" do
    described_class.new(registry, -> { [recorder.new(log, :first), recorder.new(log, :second)] }).call
    expect(log).to eq(%i[first second])
  end

  it "seals the registry" do
    described_class.new(registry, -> { [] }).call
    expect(registry).to be_sealed
  end

  it "raises when a candidate fails" do
    failing = Class.new { def require_extension = raise(Aethor::Extensions::Error, "failed") }.new
    expect { described_class.new(registry, -> { [failing] }).call }.to raise_error(Aethor::Extensions::Error)
  end

  it "skips discovery once sealed" do
    registry.seal
    expect { described_class.new(registry, -> { raise "not called" }).call }.not_to raise_error
  end
end
