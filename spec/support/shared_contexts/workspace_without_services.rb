# frozen_string_literal: true

# The claims of a verb ({Aethor::Pipeline::Runtime::WorkspaceClaims}) read the services of the workspace: its
# workspace.yml and the last render. A spec of a verb that stubs the rest of the workspace gives them none, so it does
# not read the machine's own.
RSpec.shared_context "with a workspace without services" do
  let(:declared_services) { [] }

  before do
    services = Aethor::Pipeline::Runtime::WorkspaceClaims::Services.new(-> {})
    allow(services).to receive(:declared).and_return(declared_services)
    allow(Aethor::Pipeline::Runtime::WorkspaceClaims).to receive(:new).and_wrap_original do |original, **options|
      original.call(**options, services:)
    end
  end
end
