# frozen_string_literal: true

require "aethor/pipeline/runtime/workspace_lock"

RSpec.describe Aethor::Pipeline::Runtime::WorkspaceLock::Claim do
  def claim(*) = described_class.of(*)

  describe ".of" do
    it "names the service as text" do
      expect(claim(:node, :exclusive, :cart).name).to eq("cart")
    end

    it "has no service for the definition" do
      expect(claim(:definition, :shared).name).to be_nil
    end
  end

  describe ".definition" do
    it "is one claim of the definition in the mode asked" do
      expect(described_class.definition(:shared)).to eq([claim(:definition, :shared)])
    end
  end

  describe ".render" do
    it "is one exclusive claim of the render" do
      expect(described_class.render).to eq([claim(:render, :exclusive)])
    end
  end

  describe ".nodes" do
    it "is an exclusive claim for each service" do
      expect(described_class.nodes(%w[cart pay]))
        .to eq([claim(:node, :exclusive, "cart"), claim(:node, :exclusive, "pay")])
    end
  end

  describe ".checkouts" do
    it "is a claim in the mode asked for each service" do
      expect(described_class.checkouts(%w[cart], :shared)).to eq([claim(:checkout, :shared, "cart")])
    end
  end

  describe ".strongest" do
    it "keeps one claim for each lock file, the exclusive one when both are asked" do
      claims = [claim(:definition, :shared), claim(:definition, :exclusive), claim(:node, :exclusive, "cart")]
      expect(described_class.strongest(claims))
        .to eq([claim(:definition, :exclusive), claim(:node, :exclusive, "cart")])
    end
  end

  describe "#file" do
    it "names the lock file by level" do
      expect(claim(:render, :exclusive).file).to eq("render.lock")
    end

    it "names it by level and service" do
      expect(claim(:node, :exclusive, "cart").file).to eq("node-cart.lock")
    end

    it "leaves out what a path does not take" do
      expect(claim(:node, :exclusive, "../cart").file).to eq("node-.._cart.lock")
    end
  end

  describe "#order" do
    let(:levels) do
      [
        claim(:checkout, :shared, "a"),
        claim(:node, :shared, "a"),
        claim(:render, :shared),
        claim(:definition, :shared),
      ]
    end

    it "puts the levels in the order they are taken" do
      expect(levels.sort_by(&:order).map(&:level)).to eq(%i[definition render node checkout])
    end

    it "orders a level by service" do
      nodes = [claim(:node, :shared, "pay"), claim(:node, :shared, "cart")]
      expect(nodes.sort_by(&:order).map(&:name)).to eq(%w[cart pay])
    end
  end

  describe "#label" do
    it "names the level and the service" do
      expect(claim(:checkout, :shared, "cart").label).to eq("checkout cart")
    end

    it "names only the level for the definition" do
      expect(claim(:definition, :shared).label).to eq("definition")
    end
  end

  describe "#entry" do
    it "gives the file and the mode" do
      expect(claim(:render, :exclusive).entry).to eq(["render.lock", :exclusive])
    end
  end

  describe "#covered_in?" do
    it "is false for a lock this process does not hold" do
      expect(claim(:render, :exclusive)).not_to be_covered_in({})
    end

    it "is true for a lock held in the mode asked" do
      expect(claim(:render, :exclusive)).to be_covered_in("render.lock" => :exclusive)
    end

    it "is true for a shared claim of a lock held exclusive" do
      expect(claim(:definition, :shared)).to be_covered_in("definition.lock" => :exclusive)
    end

    it "refuses an exclusive claim of a lock held shared" do
      expect { claim(:definition, :exclusive).covered_in?("definition.lock" => :shared) }
        .to raise_error(Aethor::Pipeline::Runtime::WorkspaceLock::Upgrade, /definition is held shared/)
    end
  end
end
