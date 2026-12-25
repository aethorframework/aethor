# frozen_string_literal: true

require_relative "lib/aethor/version"

Gem::Specification.new do |spec|
  spec.name = "aethor"
  spec.version = Aethor::VERSION
  spec.authors = ["Aethor Framework"]
  spec.email = ["dev@aethorframework.org"]

  spec.summary = "Run a workspace of microservices locally."
  spec.description = <<~DESC.tr("\n", " ").strip
    Clones the services of a workspace, starts them with their shared infrastructure, and keeps the local
    stack running.
  DESC
  spec.homepage = "https://aethorframework.org/"
  spec.license = "Apache-2.0"
  spec.required_ruby_version = ">= 4.0"

  # What ships: the audited MANIFEST, never a glob.
  spec.files = File.read(File.expand_path("MANIFEST", __dir__)).split("\n").reject(&:empty?)
  spec.bindir = "bin"
  spec.executables = ["aethor"]
  spec.require_paths = %w[lib vendor]

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/aethorframework/aethor"
  spec.metadata["changelog_uri"] = "https://github.com/aethorframework/aethor/blob/main/CHANGELOG.md"
  spec.metadata["bug_tracker_uri"] = "https://github.com/aethorframework/aethor/issues"
  spec.metadata["rubygems_mfa_required"] = "true"
  spec.metadata["aethor_boot"] = "aethor/boot/community"

  # Runtime dependencies: the Community allowlist (spec/package/aethor_gemspec_spec.rb).
  spec.add_dependency "aethor-cli-kit", "~> 0.1.3"
  spec.add_dependency "aethor-design-system", "~> 0.1"
  spec.add_dependency "dry-validation", "~> 1.11"
  spec.add_dependency "i18n", "~> 1.15"
  spec.add_dependency "interactor", "~> 3.2"
  spec.add_dependency "json_schemer", "~> 2.0"
  spec.add_dependency "thor", "~> 1.5"
  # Leaves the default gems in Ruby 4.1; the module order and the graph validator need it.
  spec.add_dependency "tsort", "~> 0.2"
  spec.add_dependency "tty-prompt", "~> 0.23"
end
