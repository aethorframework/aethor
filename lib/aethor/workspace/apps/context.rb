# frozen_string_literal: true

module Aethor
  module Workspace
    module Apps
      # Value object passed to each init step during project initialization.
      Context = Struct.new(:repo, :path, :project_type, :skip_platform_containers, keyword_init: true)
    end
  end
end
