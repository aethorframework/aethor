# frozen_string_literal: true

require "aethor/interactors/commands/workspace/remove"

RSpec.describe Aethor::Interactors::Commands::Workspace::Remove do
  def steps
    [
      Aethor::Interactors::Steps::Workspace::PlanRemoval,
      Aethor::Interactors::Steps::Stack::RemoveService,
      Aethor::Interactors::Steps::Workspace::DropRepository,
      Aethor::Interactors::Steps::Stack::Refresh,
      Aethor::Interactors::Steps::Repositories::DeleteClone,
    ]
  end

  it "checks the service, removes its container while the stack has it, drops it, renders again, then deletes" do
    expect(described_class.organized).to eq(steps)
  end
end
