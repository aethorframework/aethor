# frozen_string_literal: true

require "aethor/extensions/aggregates"

RSpec.describe Aethor::Extensions::Aggregates do
  subject(:holder) do
    extensions = [first, second]
    Class.new do
      include Aethor::Extensions::Aggregates

      define_method(:initialize) { @extensions = extensions }
    end.new
  end

  let(:first) { Data.define(*lists).new(*lists.map { |list| [:"#{list}_one"] }) }
  let(:second) { Data.define(*lists).new(*lists.map { |list| [:"#{list}_two"] }) }

  let(:lists) do
    %i[
      commands_paths
      doctor_check_classes
      locale_globs
      pack_file_names
      static_site_providers
      configuration_kinds
    ]
  end

  %i[
    commands_paths
    doctor_check_classes
    locale_globs
    pack_file_names
    static_site_providers
    configuration_kinds
  ].each do |list|
    it "joins the #{list} of every extension in order" do
      expect(holder.public_send(list)).to eq([:"#{list}_one", :"#{list}_two"])
    end
  end
end
