# frozen_string_literal: true

require "aethor/boot/failure"

RSpec.describe Aethor::Boot::Failure do
  let(:error) do
    NameError.new("uninitialized constant NullManifest\nDid you mean?  Manifest").tap do |raised|
      raised.set_backtrace(%w[lib/one.rb:1 lib/two.rb:2])
    end
  end

  it "names the verb and the first line of the error, and how to see more" do
    expect(described_class.message(error, %w[init]))
      .to eq("aethor init stopped: uninitialized constant NullManifest\nRun it again with -v for the details.")
  end

  it "adds the class and the backtrace with -v" do
    expect(described_class.message(error, %w[init -v]).lines.map(&:chomp).drop(1))
      .to eq(["NameError", "  lib/one.rb:1", "  lib/two.rb:2"])
  end

  it "skips the options and the value of --workspace to find the verb" do
    expect(described_class.verb(%w[-w /work/shop -v up cart])).to eq("aethor up")
  end

  it "names aethor alone when the line has no verb" do
    expect(described_class.verb(%w[-v])).to eq("aethor")
  end
end
