# frozen_string_literal: true

RSpec.describe Aethor::Pipeline::Doctor::Checks::Base do
  {
    ok: [:ok, { error?: false, warning?: false }],
    warning: [:warning, { warning?: true }],
    error: [:error, { error?: true }],
  }.each do |helper, (status, predicates)|
    describe ".#{helper}" do
      it "builds a #{status} finding without resolution" do
        expect(described_class.public_send(helper, :check, "msg"))
          .to have_attributes(id: :check, status:, message: "msg", resolution: nil, **predicates)
      end

      it "keeps the resolution" do
        expect(described_class.public_send(helper, :check, "msg", %w[a b]).resolution).to eq(%w[a b])
      end
    end
  end

  it "builds findings of the Finding class" do
    expect(described_class.ok(:x, "y")).to be_a(Aethor::Pipeline::Doctor::Finding)
  end
end
