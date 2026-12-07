# frozen_string_literal: true

require "aethor/interactors/steps/repositories/link_skills"

RSpec.describe Aethor::Interactors::Steps::Repositories::LinkSkills do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:source_present) { true }

  let(:source) do
    instance_double(Aethor::Workspace::Skills::SkillsSource, enabled?: true, present?: source_present)
  end

  let(:repos) do
    %w[cart orders].map do |name|
      Aethor::Config::Entries::Repository.new(alias: name, remote: "git@github.com:acme/#{name}.git", root: "/work")
    end
  end

  let(:failed) do
    Interactor::Context.new(error: "nonempty directory blocks .agents/skills").tap do |context|
      context.fail!
    rescue Interactor::Failure
      nil
    end
  end

  def skills = Aethor::Interactors::Steps::Apps::Skills

  before do
    allow(Aethor::Workspace::Apps::ProjectInitializer).to receive(:present_entries).and_return(repos)
    allow(Aethor::Workspace::Skills::SkillsSource).to receive(:new).and_return(source)
    allow(skills).to receive(:call).and_return(Interactor::Context.new)
  end

  it "fetches the skills copy for the first app only" do
    described_class.call(shell:)
    expect(skills).to have_received(:call).with(hash_including(fetched: true)).once
  end

  it "links every app" do
    described_class.call(shell:)
    expect(skills).to have_received(:call).twice
  end

  context "when skills are off" do
    before do
      allow(source).to receive(:enabled?).and_return(false)
    end

    it "links no app" do
      described_class.call(shell:)
      expect(skills).not_to have_received(:call)
    end
  end

  context "when linking fails" do
    before do
      allow(skills).to receive(:call).and_return(failed)
    end

    it "warns and goes on" do
      expect(described_class.call(shell:)).to be_success
    end

    it "names the app with the reason" do
      described_class.call(shell:)
      expect(shell)
        .to have_received(:say_status)
        .with(:warn, "Skills not linked for cart: nonempty directory blocks .agents/skills.", :yellow)
    end

    it "does not repeat a reason the skills step already printed" do
      failed.reported = true
      described_class.call(shell:)
      expect(shell).to have_received(:say_status).with(:warn, "Skills not linked for cart.", :yellow)
    end
  end

  context "when the skills copy cannot be fetched" do
    let(:source_present) { false }

    it "stops after the first app" do
      described_class.call(shell:)
      expect(skills).to have_received(:call).once
    end
  end
end
