# frozen_string_literal: true

# Writes aethor.rgba, the raster the terminal logo is sampled from, into the aethor-cli-kit checkout
# (AethorKit::Logo), from the logo of the apps portal:
#
#   ruby dev/logo/build.rb
#
# Needs ImageMagick (`magick`). The portal logo cuts the bolt out of the lower figure, which vanishes at
# 12 to 16 columns, so the terminal mark fills the bolt and strokes it instead. Run it again when the
# portal logo changes, and commit the result.
require "open3"

# Builds the terminal mark from the portal logo.
module LogoBuild
  SOURCE = File.expand_path("../../lib/aethor/pipeline/rendering/workspace_apps/templates/aethor-logo.svg", __dir__)
  # The checkout of aethor-cli-kit next to this one, or the one +AETHOR_CLI_KIT+ names.
  TARGET = File.join(
    File.expand_path(ENV.fetch("AETHOR_CLI_KIT", "../../../cli-kit"), __dir__),
    "lib/aethor_kit/logo/aethor.rgba",
  )
  # Width and height of the raster, in the proportions of the logo (216 x 302).
  SIZE = [108, 151].freeze
  BOLT = '<polygon points="168,181 98,244 134,236 128,308 182,222 158,230" fill="#FFE98A" ' \
         'stroke="#FFE98A" stroke-width="6" stroke-linejoin="round"/>'
  CLIP = %r{\s*<clipPath id="cut">.*?</clipPath>\s*<g clip-path="url\(#cut\)">}m

  module_function

  # @return [String] the portal logo without the cut, with the bolt drawn over the lower figure
  def terminal_svg
    File.read(SOURCE).sub(CLIP, "\n  <g>").sub("</svg>", "  #{BOLT}\n</svg>")
  end

  # @return [String] the raw RGBA bytes, row by row
  def raster
    command = %W[magick -background none -density 600 svg:- -resize #{SIZE.join("x")}! -depth 8 rgba:-]
    bytes, error, status = Open3.capture3(*command, stdin_data: terminal_svg, binmode: true)
    raise "magick failed: #{error}" unless status.success?

    bytes
  end

  # @return [void]
  def write
    File.binwrite(TARGET, "AETHOR #{SIZE.join(" ")}\n#{raster}")
    puts "wrote #{TARGET} (#{SIZE.join("x")})"
  end
end

LogoBuild.write if $PROGRAM_NAME == __FILE__
