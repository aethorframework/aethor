# frozen_string_literal: true

RSpec.describe RdocCheck, :slow do
  it "parses every file of lib/, as gem install does" do
    expect(described_class.new(REPO_ROOT).run.to_h).to eq(success: true, errors: "")
  end
end
