# frozen_string_literal: true

# The files that mirror each verb of `lib/aethor/cli/commands/<group>/<verb>.rb`:
# its interactor, the specs of both, its CLI locale, and the interactor's locale
# when the interactor prints (it defines `SCOPE`; a pure organizer does not).
# `help` renders Thor's help and has no interactor.
class CommandMirror
  WITHOUT_INTERACTOR = ["root/help"].freeze

  # @param root [String] repository root
  def initialize(root)
    @root = root
  end

  # @return [Array<String>] `group/verb` for every CLI verb
  def verbs
    Dir
      .glob("cli/commands/*/*.rb", base: lib)
      .map { |path| path.delete_prefix("cli/commands/").delete_suffix(".rb") }
      .sort
  end

  # @return [Array<String>] `group/verb` for every file under `interactors/commands/`
  def interactors
    Dir
      .glob("interactors/commands/**/*.rb", base: lib)
      .map { |path| path.delete_prefix("interactors/commands/").delete_suffix(".rb") }
      .sort
  end

  # @param verb [String] `group/verb`
  # @return [Array<String>] the mirrored paths of +verb+ that do not exist
  def missing(verb)
    expected(verb).reject { |path| File.file?(File.join(@root, path)) }
  end

  private

  def lib
    File.join(@root, "lib/aethor")
  end

  def expected(verb)
    [
      "spec/aethor/cli/commands/#{verb}_spec.rb",
      "config/locales/cli/commands/#{verb}/en.yml",
      *interactor_paths(verb),
    ]
  end

  def interactor_paths(verb)
    return [] if WITHOUT_INTERACTOR.include?(verb)

    paths = %W[lib/aethor/interactors/commands/#{verb}.rb spec/aethor/interactors/commands/#{verb}_spec.rb]
    paths << "config/locales/interactors/commands/#{verb}/en.yml" if prints?("interactors/commands/#{verb}.rb")
    paths
  end

  # @param path [String] under `lib/aethor/`
  def prints?(path)
    file = File.join(lib, path)
    File.file?(file) && File.read(file).match?(/^\s*SCOPE = /)
  end
end
