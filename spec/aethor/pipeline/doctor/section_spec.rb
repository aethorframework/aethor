# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Section do
  describe ".of" do
    it "is the section a check names" do
      expect(described_class.of(Aethor::Pipeline::Doctor::Checks::Lock)).to eq(:machine)
    end

    it "is the workspace for a check that names none, such as an extension's" do
      expect(described_class.of(Class.new)).to eq(:workspace)
    end

    it "is the workspace for a check that names an unknown one" do
      check = Class.new.tap { |klass| klass.define_singleton_method(:section) { :elsewhere } }
      expect(described_class.of(check)).to eq(:workspace)
    end
  end

  it "labels every section" do
    expect(described_class::ORDER.map { |name| described_class::Group.new(name:, findings: []).label })
      .to eq(["Workspace", "This machine", "Containers", "Services"])
  end
end
