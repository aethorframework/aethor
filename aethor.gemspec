# frozen_string_literal: true

require_relative "lib/aethor/version"
require_relative "lib/aethor/support/ruby_version"

ruby_version = Aethor::Support::RubyVersion.read

Gem::Specification.new do |spec|
  spec.name = "aethor"
  spec.version = Aethor::VERSION
  spec.authors = ["Aethor Framework"]
  spec.email = ["dev@aethorframework.org"]

  spec.summary = "Run a set of Rails API microservices as one local ecosystem."
  spec.description = <<~DESC.tr("\n", " ").strip
    Describe your services and the shared infrastructure in a workspace pack;
    aethor clones the repositories, renders the Docker Compose stack and keeps it running.
  DESC
  spec.homepage = "https://aethorframework.org/"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 4.0"

  # Explicit audited manifest — never Dir.glob("**/*").
  manifest_path = File.expand_path("MANIFEST", __dir__)
  spec.files = File.read(manifest_path).split("\n").reject(&:empty?)
  spec.bindir = "bin"
  spec.executables = ["aethor"]
  spec.require_paths = %w[lib vendor]

  # Runtime dependencies: the Community allowlist only
  spec.add_dependency("aethor-cli-kit", "~> 0.1.0")
  spec.add_dependency("aethor-design-system", "~> 0.1")
  spec.add_dependency("dry-validation", "~> 1.11")
  spec.add_dependency("i18n", "~> 1.15")
  spec.add_dependency("interactor", "~> 3.2")
  spec.add_dependency("json_schemer", "~> 2.0")
  spec.add_dependency("thor", "~> 1.5")
  # Leaves the default gems in Ruby 4.1; the module order and the graph validator need it.
  spec.add_dependency("tsort", "~> 0.2")
  spec.add_dependency("tty-prompt", "~> 0.23")

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/aethorframework/aethor"
  spec.metadata["changelog_uri"] = "https://github.com/aethorframework/aethor/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/aethorframework/aethor/issues"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["aethor_boot"] = "aethor/boot/community"
end
