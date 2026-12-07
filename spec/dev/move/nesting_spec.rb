# frozen_string_literal: true

require_relative "../../../dev/move"

RSpec.describe Dev::Move::Nesting do
  subject(:rewritten) { described_class.new(from:, to:).rewrite(source) }

  let(:from) { %w[Aethor Interactors Repos CloneRepos] }
  let(:to) { %w[Aethor Interactors Steps Repositories CloneRepos] }

  let(:source) do
    <<~RUBY
      # frozen_string_literal: true

      require_relative "../base"

      module Aethor
        module Interactors
          module Repos
            # Clones the missing repositories.
            class CloneRepos < Base
              SCOPE = "x"

              def call
                nil
              end
            end
          end
        end
      end
    RUBY
  end

  it "builds the new chain of modules" do
    expect(rewritten).to include("module Aethor\n  module Interactors\n    module Steps\n      module Repositories\n")
  end

  it "keeps the superclass and the comment of the class" do
    expect(rewritten).to include("        # Clones the missing repositories.\n        class CloneRepos < Base\n")
  end

  it "keeps the lines above the chain" do
    expect(rewritten).to start_with("# frozen_string_literal: true\n\nrequire_relative \"../base\"\n\n")
  end

  it "re-indents the body by the change in depth" do
    expect(rewritten).to include("\n          def call\n            nil\n          end\n")
  end

  it "closes every module it opens" do
    expect(rewritten).to end_with("          end\n        end\n      end\n    end\n  end\nend\n")
  end

  context "when the file goes one level up" do
    let(:from) { %w[Aethor Interactors App Concerns ComposeExec] }
    let(:to) { %w[Aethor Interactors Concerns ComposeExec] }

    let(:source) do
      <<~RUBY
        module Aethor
          module Interactors
            module App
              module Concerns
                module ComposeExec
                  X = 1
                end
              end
            end
          end
        end
      RUBY
    end

    let(:expected) do
      <<~RUBY
        module Aethor
          module Interactors
            module Concerns
              module ComposeExec
                X = 1
              end
            end
          end
        end
      RUBY
    end

    it "removes the level and its end" do
      expect(rewritten).to eq(expected)
    end
  end

  context "when the chain is written on one line" do
    let(:source) { "module Aethor::Interactors::Repos\n  class CloneRepos\n  end\nend\n" }

    it "gives up" do
      expect(rewritten).to be_nil
    end
  end

  context "when code sits between two levels of the chain" do
    let(:from) { %w[Aethor Platform Runtime ImageReference] }
    let(:to) { %w[Aethor Pipeline Runtime ImageReference] }

    let(:source) do
      <<~RUBY
        module Aethor
          module Platform
            module Runtime
              ImageReference = Data.define(:host)

              # Parsing rules.
              class ImageReference
              end
            end
          end
        end
      RUBY
    end

    it "leaves the file alone rather than drop that code" do
      expect(rewritten).to be_nil
    end
  end

  context "when the file reopens a class of the old chain" do
    let(:from) { %w[Aethor Helpers PlatformStack ImageDigest] }
    let(:to) { %w[Aethor Pipeline Runtime PlatformStack ImageDigest] }

    let(:source) do
      <<~RUBY
        module Aethor
          module Helpers
            class PlatformStack
              module ImageDigest
              end
            end
          end
        end
      RUBY
    end

    it "keeps it a class at its new depth" do
      expect(rewritten).to include("  module Pipeline\n    module Runtime\n      class PlatformStack\n")
    end
  end
end
