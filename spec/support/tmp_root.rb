# frozen_string_literal: true

require "tmpdir"

# Provides `root` via example metadata (avoids RSpec/InstanceVariable on @root).
module TmpRoot
  class << self
    def inside_tmp_dir(example)
      Dir.mktmpdir("aethor") do |dir|
        example.metadata[:tmp_root] = dir
        example.run
      end
    end

    def included(base)
      base.around { |example| TmpRoot.inside_tmp_dir(example) }
      base.let(:root) { RSpec.current_example.metadata.fetch(:tmp_root) }
    end
  end
end
