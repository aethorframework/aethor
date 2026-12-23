# frozen_string_literal: true

require "aethor/extensions/contributions"

RSpec.describe Aethor::Extensions::Contributions do
  subject(:holder) do
    Class.new do
      include Aethor::Extensions::Contributions

      def initialize
        @lists = Hash.new { |hash, key| hash[key] = [] }
      end
    end.new
  end

  %i[
    configuration_kinds
    adapter_registrations
    commands_paths
    doctor_check_classes
    locale_globs
    package_names
    pack_file_names
    static_site_providers
  ].each do |list|
    it "reads the #{list} list as an empty array until something is added" do
      expect(holder.public_send(list)).to eq([])
    end

    it "reads back what was added to the #{list} list" do
      holder.public_send(list) << :entry
      expect(holder.public_send(list)).to eq([:entry])
    end
  end
end
