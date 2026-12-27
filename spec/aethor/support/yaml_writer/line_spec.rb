# frozen_string_literal: true

require "aethor/support/yaml_writer"

RSpec.describe Aethor::Support::YamlWriter::Line do
  subject(:line) { described_class.new(text: "  name: sample # its name") }

  it "reads its key" do
    expect(line.key).to eq("name")
  end

  it "reads its value without the comment" do
    expect(line.value).to eq("sample")
  end

  it "keeps the comment with a new value" do
    expect(line.with_value("shop").text).to eq("  name: shop # its name")
  end

  it "renames its key" do
    expect(line.renamed("title").text).to eq("  title: sample # its name")
  end

  context "with a comment only" do
    subject(:line) { described_class.new(text: "  # a note") }

    it { is_expected.not_to be_content }
  end

  context "with a list item" do
    subject(:line) { described_class.new(text: "  - app") }

    it { is_expected.to be_item }
  end
end
