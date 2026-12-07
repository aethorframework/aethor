# frozen_string_literal: true

# Keeps the platform compose path away from the artifact under test so no compose project prefix is added.
RSpec.shared_context "with platform compose elsewhere" do
  before do
    allow(Aethor::Pipeline::Runtime::Discovery)
      .to receive(:default_compose_path)
      .and_return(Pathname("/platform/render/platform.compose.yml"))
  end
end
