# frozen_string_literal: true

require "pathname"

# Module document with only what Lock::ImageCatalog reads: its name and its compose asset.
ModuleDocumentFixture = Struct.new(:dir, :name) do
  # @return [Pathname]
  def compose_path = Pathname.new(dir).join("#{name}.compose.yml")

  # @return [Struct]
  def metadata = Struct.new(:name).new(name)

  # @param image [String]
  # @return [void]
  def write_image(image)
    compose_path.write("services:\n  #{name}:\n    image: #{image}\n")
  end
end
