# frozen_string_literal: true

require "cgi"

require_relative "schema"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # Inline logo of a tool for the apps portal. Bundled logos take the text color of their
        # card, a tool without one gets its initial.
        module PortalLogo
          ICONS_DIR = File.join(Schema::TEMPLATES_DIR, "icons")
          SVG_OPEN = "<svg "
          ATTRIBUTES = 'class="logo" aria-hidden="true" focusable="false" fill="currentColor" '

          module_function

          # @param module_name [String]
          # @return [String] HTML
          def html(module_name)
            path = File.join(ICONS_DIR, "#{File.basename(module_name.to_s)}.svg")
            return initial(module_name) unless File.file?(path)

            File.read(path).sub(%r{<title>.*?</title>}m, "").sub(SVG_OPEN, "#{SVG_OPEN}#{ATTRIBUTES}").strip
          end

          # @param module_name [String]
          # @return [String] HTML
          def initial(module_name)
            letter = CGI.escapeHTML(module_name.to_s[0].to_s.upcase)
            %(<span class="logo logo-initial" aria-hidden="true">#{letter}</span>)
          end
        end
      end
    end
  end
end
