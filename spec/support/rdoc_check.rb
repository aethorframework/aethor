# frozen_string_literal: true

require "open3"

# What `gem install aethor` runs on the gem's files: RDoc, which stops the install when it cannot parse a file
# of lib/ (it cannot nest a class under a constant that holds a Data class, for example). RDoc is a bundled gem,
# outside the bundle, so it runs in a process of its own.
class RdocCheck
  # Outcome of {#run}: +success+ says whether RDoc parsed every file of lib/, and +errors+ is what it printed on
  # stderr.
  Result = Data.define(:success, :errors)

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Result] the outcome of RDoc's dry run over lib/
  def run
    _out, err, status = Bundler.with_unbundled_env do
      Open3.capture3(Gem.ruby, "-S", "rdoc", "--dry-run", "--quiet", "lib", chdir: @root)
    end
    Result.new(success: status.success?, errors: err)
  end
end
