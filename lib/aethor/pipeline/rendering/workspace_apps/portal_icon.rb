# frozen_string_literal: true

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Inline icon of the apps portal: a line drawing of aethor-design-system, in the colour of its text. The model
        # names an icon by its key; a page that draws one asks for it here.
        module PortalIcon
          ATTRIBUTES = 'aria-hidden="true" focusable="false" '
          SVG_OPEN = "<svg "

          module_function

          # @param key [String, Symbol] an icon of {AethorDesign::Components::Icons::KEYS}
          # @return [String] the drawing as inline SVG; the default icon for a key it does not know
          def svg(key)
            icons = AethorDesign::Components::Icons
            name = key.to_s
            name = icons::DEFAULT unless icons::KEYS.include?(name)
            File.read(AethorDesign.path("components/icons/#{name}.svg")).strip.sub(SVG_OPEN, "#{SVG_OPEN}#{ATTRIBUTES}")
          end
        end
      end
    end
  end
end
