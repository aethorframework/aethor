# frozen_string_literal: true

require "stringio"

# Builds version rows from strings.
module SelfUpdateRows
  module_function

  # @param latest [String, nil] +nil+ when the gem server has no release
  def build(name, current, latest)
    Aethor::Interactors::Steps::SelfUpdate::PackageVersions::Row
      .new(name:, current: Gem::Version.new(current), latest: latest && Gem::Version.new(latest))
  end
end

# Doubles shared by the self-update interactor specs. Nothing reaches the network or
# runs a real +gem+, +git+ or +bundle+.
RSpec.shared_context "with self-update doubles" do
  let(:shell) { instance_double(Thor::Shell::Basic, say_status: nil, say: nil) }
  let(:package_versions) { instance_double(Aethor::Interactors::Steps::SelfUpdate::PackageVersions, rows:) }
  let(:rows) { [] }
  let(:flags) { {} }
  let(:context_extra) { {} }

  def run_step
    spinner = instance_double(TTY::Spinner, output: StringIO.new)
    described_class.call(
      shell:,
      spinner_factory: ->(_message) { spinner },
      check: flags.fetch(:check, false),
      options: { verbose: flags.fetch(:verbose, false) },
      package_versions:,
      **context_extra,
    )
  end

  def said?(pattern)
    have_received(:say_status).with(anything, pattern, anything)
  end
end
