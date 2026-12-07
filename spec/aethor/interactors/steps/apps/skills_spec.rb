# frozen_string_literal: true

require "fileutils"

RSpec.describe Aethor::Interactors::Steps::Apps::Skills do
  include_context "with an isolated state home"

  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil) }
  let(:app_root) { File.join(data_home, "app").tap { |path| FileUtils.mkdir_p(path) } }
  let(:link) { File.join(app_root, ".agents", "skills") }

  def run(**context)
    described_class.call(shell:, app_root:, **context)
  end

  around do |example|
    env_scope.with("AETHOR_SKILLS_URL" => File.join(data_home, "missing")) { example.run }
  end

  context "when no copy exists and the download fails" do
    it "fails" do
      expect(run.error).to eq("skills are not available")
    end

    it "tells the user how to recover" do
      run
      expect(shell).to have_received(:say_status).with(:warn, /run aethor sync again/, :yellow)
    end
  end

  context "when skills are off" do
    before do
      off = instance_double(Aethor::Workspace::Skills::SkillsSource, enabled?: false)
      allow(Aethor::Workspace::Skills::SkillsSource).to receive(:new).and_return(off)
    end

    it "succeeds without linking" do
      expect(run).to be_success
    end

    it "says nothing" do
      run
      expect(shell).not_to have_received(:say_status)
    end
  end

  context "with a copy fetched earlier in the run" do
    let(:copy) { File.join(data_home, "skills").tap { |path| FileUtils.mkdir_p(path) } }

    let(:source) do
      instance_double(Aethor::Workspace::Skills::SkillsSource, enabled?: true, present?: true, path: copy)
    end

    before do
      allow(Aethor::Workspace::Skills::SkillsSource).to receive(:new).and_return(source)
    end

    it "links the app to the copy" do
      run(fetched: true)
      expect(File.readlink(link)).to eq(copy)
    end

    it "reports the link" do
      run(fetched: true)
      expect(shell).to have_received(:say_status).with(:ok, "Linked .agents/skills in app", :green)
    end

    it "fails when a nonempty directory is in the way" do
      FileUtils.mkdir_p(link)
      File.write(File.join(link, "mine.md"), "kept")
      expect(run(fetched: true).error).to eq("nonempty directory blocks .agents/skills")
    end
  end
end
