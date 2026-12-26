# frozen_string_literal: true

require "aethor/support/yaml_writer"

RSpec.describe Aethor::Support::YamlWriter::Span do
  subject(:document) { described_class.document(lines) }

  let(:lines) do
    [
      "metadata:",
      "  name: sample",
      "",
      "services:",
      "  app: {}",
    ].map { |text| Aethor::Support::YamlWriter::Line.new(text:) }
  end

  it "finds a top-level key" do
    expect(document.find("services")).to eq(3)
  end

  it "takes the lines under a key up to the next key at its level" do
    expect(document.under(0).to).to eq(3)
  end

  it "takes the indentation of the keys under a key" do
    expect(document.under(0).child_indent).to eq(2)
  end

  it "writes an entry at the end of a mapping" do
    expect(document.under(0).with_entry("title" => "Sample").map(&:text).take(3))
      .to eq(["metadata:", "  name: sample", "  title: Sample"])
  end

  it "sets a new section of the document apart" do
    expect(document.with_entry("network" => {}).map(&:text).last(2)).to eq(["", "network: {}"])
  end

  context "with a list under a key" do
    let(:lines) { ["services:", "  - app"].map { |text| Aethor::Support::YamlWriter::Line.new(text:) } }

    it "is a list" do
      expect(document.under(0)).to be_list
    end
  end
end
