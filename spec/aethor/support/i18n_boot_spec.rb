# frozen_string_literal: true

require "tmpdir"

RSpec.describe Aethor::Support::I18nBoot do
  let(:reset) { CommunitySpecHelpers::ExtensionsReset.new }
  let(:directory) { Dir.mktmpdir("aethor-locales") }
  let(:locale_file) { File.join(directory, "sample.yml") }

  before do
    File.write(locale_file, "en:\n  extension_sample:\n    greeting: hello\n")
  end

  around do |example|
    original = I18n.load_path.dup
    reset.call { example.run }
  ensure
    I18n.load_path.replace(original)
    described_class.configure!
    FileUtils.remove_entry(directory)
  end

  it "adds extension locale files to the load path" do
    Aethor::Extensions.register("sample") { |extension| extension.locales(File.join(directory, "*.yml")) }
    described_class.configure!
    expect(I18n.load_path).to include(locale_file)
  end

  it "makes extension translations available" do
    Aethor::Extensions.register("sample") { |extension| extension.locales(File.join(directory, "*.yml")) }
    described_class.configure!
    expect(I18n.t("extension_sample.greeting")).to eq("hello")
  end

  it "ignores locale files that no extension registered" do
    described_class.configure!
    expect(I18n.load_path).not_to include(locale_file)
  end

  it "reports configured once the package locales are loaded" do
    described_class.configure!
    expect(described_class).to be_configured
  end
end
