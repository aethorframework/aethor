# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Pack::ConfigurationLayout do
  subject(:layout) { described_class.new(root) }

  include_context "with a seeded pack"

  it "has no errors for the seeded pack" do
    expect(layout.errors).to be_empty
  end

  it "reports no unsupported names for the seeded pack" do
    expect(layout.unsupported_names).to be_empty
  end

  it "takes the packaged default when the pack has no local file" do
    FileUtils.rm_f(File.join(pack_dir, "local.yml"))
    expect(layout.errors).to be_empty
  end

  it "reports a flat file as unsupported" do
    write_configuration("review.yml")
    expect(layout.unsupported_names).to eq(["review"])
  end

  it "reports a file in a subdirectory as unsupported" do
    write_configuration("other/review.yml")
    expect(layout.unsupported_names).to eq(["review"])
  end

  it "does not report the files of the state" do
    write_configuration("state/apply/local/default/_/checkpoint.yml")
    expect(layout.unsupported_names).to be_empty
  end

  it "does not report the variants" do
    write_configuration("profiles/minimal.yml")
    expect(layout.unsupported_names).to be_empty
  end

  it "leaves the retired entries to the loader" do
    write_configuration("workstation.yml")
    write_configuration("configurations/local.yml")
    expect(layout.unsupported_names).to be_empty
  end

  it "lists each unsupported name once, sorted" do
    write_configuration("other/zeta.yml")
    write_configuration("alpha.yml")
    expect(layout.unsupported_names).to eq(%w[alpha zeta])
  end

  context "with a file an extension owns" do
    before do
      Aethor::Extensions.register("files") { |extension| extension.pack_files("api.yml") }
      write_configuration("api.yml")
    end

    it "does not report the file as unsupported" do
      expect(layout.unsupported_names).to be_empty
    end

    it "still reports another file" do
      write_configuration("other.yml")
      expect(layout.unsupported_names).to eq(["other"])
    end

    it "still reports a file of the same name in a subdirectory" do
      FileUtils.rm_f(File.join(pack_dir, "api.yml"))
      write_configuration("deeper/api.yml")
      expect(layout.unsupported_names).to eq(["api"])
    end
  end

  context "with a kind registered" do
    before do
      register_fake_kind.call
      write_configuration("extra/one.yml")
    end

    it "lists the names the kind owns" do
      expect(layout.kind_names(Aethor::Extensions.configuration_kind(:fake))).to eq(["one"])
    end

    it "does not report the kind's files as unsupported" do
      expect(layout.unsupported_names).to be_empty
    end

    it "keeps the kind's directory next to workspace.yml" do
      expect(Aethor::Pipeline::Pack::Paths.kind_dir(root, Aethor::Extensions.configuration_kind(:fake)))
        .to eq(File.join(pack_dir, "extra"))
    end

    it "reports an invalid name inside the kind directory" do
      write_configuration("extra/Bad_Name.yml")
      expect(layout.errors.first).to include("invalid configuration name \"Bad_Name\"")
    end
  end
end
