# frozen_string_literal: true

require "aethor/workspace/apps/context"

RSpec.describe Aethor::Workspace::Apps::Context do
  subject(:context) { described_class.new(repo: "cart", path: "/cart", project_type: :rails) }

  it { is_expected.to have_attributes(repo: "cart", path: "/cart", project_type: :rails) }
  it { expect(context.skip_platform_containers).to be_nil }
end
