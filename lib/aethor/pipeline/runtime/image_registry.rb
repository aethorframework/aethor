# frozen_string_literal: true

module Aethor
  module Pipeline
    module Runtime
      # Where a runtime pulls an image whose name has no registry, and what it asks a registry for
      # ({HostHooks#image_registry}): +host+ the registry of unqualified names, +aliases+ the other names of that
      # host, +library+ the namespace of a one-component name there (or nil), +manifest_types+ the manifest media
      # types it accepts.
      ImageRegistry = Data.define(:host, :aliases, :library, :manifest_types)
    end
  end
end
