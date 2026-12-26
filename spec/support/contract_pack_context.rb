# frozen_string_literal: true

require "fileutils"
require "yaml"

# A temporary product root whose +workspace.yml+ declares the example pack's default profile as capabilities, and
# whose host's file holds the example's host choices, plus helpers to write a +local.yml+, a variant in
# +profiles/+ and a service's +aethor.yml+. Needs +TmpRoot+ (or another +root+).
RSpec.shared_context "with a contract pack" do
  let(:pack_dir) { File.join(root, ".aethor") }

  let(:capabilities) do
    {
      "database" => {
        "contract" => { "engine" => "postgresql", "version" => "18" },
        "module" => "postgres",
        "version" => "18.6",
        "resources" => { "memory" => "512Mi" },
      },
      "cache" => {
        "contract" => { "engine" => "redis", "version" => "8" },
        "module" => "redis",
        "version" => "8.8",
      },
      "observability" => { "metrics" => { "module" => "prometheus", "version" => "3.16.0" } },
    }
  end

  let(:workspace) do
    {
      "apiVersion" => "aethorframework.org/v1alpha1",
      "kind" => "Workspace",
      "metadata" => { "name" => "sample" },
      "services" => { "app" => { "repository" => { "remote" => "git@github.com:example/app.git" } } },
      "network" => { "domain" => "sample.localhost" },
      "policy" => { "lifecycle" => "persistent", "destroy" => "expected" },
      "capabilities" => capabilities,
    }
  end

  let(:host) do
    {
      "runtime" => "docker",
      "runtime_manager" => "mise",
      "ingress" => { "adapter" => "traefik", "version" => "3.7" },
      "dns" => "docker",
      "tls" => "mkcert",
    }
  end

  def write_pack(local: nil)
    FileUtils.mkdir_p(pack_dir)
    File.write(File.join(pack_dir, "workspace.yml"), YAML.dump(workspace))
    File.write(File.join(pack_dir, "local.yml"), YAML.dump(local)) if local
    host.each { |key, value| Aethor::Config::HostFile.default.write!(key, value) }
  end

  # @param name [String]
  # @param sections [Hash] what the variant says besides its envelope
  def write_variant(name, **sections)
    envelope = {
      "apiVersion" => "aethorframework.org/v1alpha1",
      "kind" => "Profile",
      "metadata" => { "name" => name },
    }
    write_variant_file(name, YAML.dump(envelope.merge(sections.transform_keys(&:to_s))))
  end

  def write_variant_file(name, content)
    FileUtils.mkdir_p(File.join(pack_dir, "profiles"))
    File.write(File.join(pack_dir, "profiles", "#{name}.yml"), content)
  end

  def select_profile(name)
    FileUtils.mkdir_p(File.join(pack_dir, "state"))
    File.write(File.join(pack_dir, "state", "profile"), "#{name}\n")
  end

  # @param service [String]
  # @param spec [Hash] the +spec+ of its +aethor.yml+ besides its runtime
  def write_service_manifest(service, spec)
    manifest = {
      "apiVersion" => "aethorframework.org/v1",
      "kind" => "Service",
      "metadata" => { "name" => service },
      "spec" => { "runtime" => "rails" }.merge(spec),
    }
    FileUtils.mkdir_p(File.join(root, service))
    File.write(File.join(root, service, "aethor.yml"), YAML.dump(manifest))
  end
end
