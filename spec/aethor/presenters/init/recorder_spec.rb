# frozen_string_literal: true

require "aethor/presenters/init/recorder"

RSpec.describe Aethor::Presenters::Init::Recorder do
  subject(:recorder) { described_class.new(shell) }

  let(:shell) { RecordingShell.new }

  before do
    recorder.say("Seeded the pack.")
    recorder.say_status(:ok, "cart ready", :green)
    recorder.say_status(:warn, "pay has no Dockerfile", :yellow)
  end

  it "prints nothing while it records" do
    expect(shell.lines).to be_empty
  end

  it "lists the warnings and errors" do
    expect(recorder.problems).to eq(["pay has no Dockerfile"])
  end

  it "replays the lines as the steps said them" do
    recorder.replay
    expect(shell.lines)
      .to eq(["Seeded the pack.", "          ok  cart ready", "        warn  pay has no Dockerfile"])
  end

  it "passes colors to the shell" do
    expect(recorder.set_color("text", :red)).to eq("text")
  end

  it "names the shell it records for" do
    expect(recorder.shell).to be(shell)
  end
end
