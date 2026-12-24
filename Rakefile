# frozen_string_literal: true

require "bundler/gem_tasks"
require "rspec/core/rake_task"
require "rubocop/rake_task"

RSpec::Core::RakeTask.new(:spec)
RuboCop::RakeTask.new

desc "Build gem then run installed-gem acceptance"
task :acceptance do
  sh "script/installed_gem_acceptance"
end

desc "Build the gem and install it in the sandbox; sandbox[--reset] removes the installed gems first (bin/sandbox)"
task :sandbox, [:reset] do |_task, args|
  require_relative "script/sandbox"
  sandbox = AethorSandbox.new(root: __dir__)
  args[:reset] == "--reset" ? sandbox.rebuild : sandbox.build
rescue AethorSandbox::Error => e
  abort("error  #{e.message}")
end

desc "Run tests and RuboCop"
task default: [:spec, :rubocop]
