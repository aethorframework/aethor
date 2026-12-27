# frozen_string_literal: true

require_relative "kind"

module Aethor
  module Adapters
    # The kinds of adapter, their contracts and their built-in adapters, read by {Registry}.
    #
    # The first built-in adapter of a kind is its default.
    module Kinds
      # The directory under lib/aethor/adapters each group of kinds lives in.
      GROUPS = {
        host: "host",
        capabilities: "capabilities",
        runtime: "runtime",
      }.freeze
      # What every capability adapter answers (see Capabilities::Service).
      SERVICE = %i[
        credentials
        display_name
        healthcheck_test
        module_name
        port
        routed?
      ].freeze
      # The capabilities whose adapter stands for a catalog module.
      SERVICES = %i[
        cache
        dashboards
        database
        discovery
        gateway
        ingress
        mail
        messaging
        metrics
        storage
        tls
        tracing
        tracing_backend
      ].freeze

      ALL = [
        Kind.new(
          id: :package_managers,
          group: GROUPS[:host],
          extension_name: nil,
          id_method: nil,
          contract: %i[os_keys native? supports_batch_install? command available? install uninstall installed?],
          built_in: {
            "homebrew" => %w[host/package_managers/homebrew Host::PackageManagers::Homebrew],
            "apt" => %w[host/package_managers/apt Host::PackageManagers::Apt],
            "pacman" => %w[host/package_managers/pacman Host::PackageManagers::Pacman],
          }
        ),
        Kind.new(
          id: :runtime_managers,
          group: GROUPS[:host],
          extension_name: nil,
          id_method: nil,
          contract: %i[command available? install exec],
          built_in: {
            "mise" => %w[host/runtime_managers/mise Host::RuntimeManagers::Mise],
          }
        ),
        Kind.new(
          id: :vcs,
          group: GROUPS[:host],
          extension_name: nil,
          id_method: nil,
          contract: %i[command available? clone pull],
          built_in: {
            "git" => %w[host/vcs/git Host::Vcs::Git],
          }
        ),
        Kind.new(
          id: :hook_managers,
          group: GROUPS[:host],
          extension_name: nil,
          id_method: nil,
          contract: %i[command available? install config_files install_command],
          built_in: {
            "lefthook" => %w[host/hook_managers/lefthook Host::HookManagers::Lefthook],
          }
        ),
        Kind.new(
          id: :runtime,
          group: GROUPS[:runtime],
          extension_name: nil,
          id_method: nil,
          contract: %i[runtime_id cli_name dependents available? availability execute status logs exec],
          built_in: {
            "docker" => %w[runtime/docker Runtime::Docker],
            "podman" => %w[runtime/podman Runtime::Podman],
          }
        ),
        Kind.new(
          id: :providers,
          group: GROUPS[:capabilities],
          extension_name: :provider,
          id_method: :provider_id,
          contract: %i[provider_id],
          built_in: {}
        ),
        Kind.new(
          id: :ingress,
          group: GROUPS[:capabilities],
          extension_name: :ingress,
          id_method: :ingress_id,
          contract: [*SERVICE, :ingress_id, :render],
          built_in: {
            "traefik" => %w[capabilities/ingress/traefik Capabilities::Ingress::Traefik],
          }
        ),
        Kind.new(
          id: :gateway,
          group: GROUPS[:capabilities],
          extension_name: :gateway,
          id_method: :gateway_id,
          contract: [*SERVICE, :gateway_id, :subdomain, :route_config],
          built_in: {
            "traefik" => %w[capabilities/gateway/traefik Capabilities::Gateway::Traefik],
          }
        ),
        Kind.new(
          id: :static_hosting,
          group: GROUPS[:capabilities],
          extension_name: :static_hosting,
          id_method: :static_hosting_id, contract: %i[static_hosting_id image document_root port],
          built_in: {
            "nginx" => %w[capabilities/static_hosting/nginx Capabilities::StaticHosting::Nginx],
          }
        ),
        Kind.new(
          id: :database,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "postgres" => %w[capabilities/database/postgres Capabilities::Database::Postgres],
          }
        ),
        Kind.new(
          id: :cache,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "redis" => %w[capabilities/cache/redis Capabilities::Cache::Redis],
          }
        ),
        Kind.new(
          id: :messaging,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "rabbitmq" => %w[capabilities/messaging/rabbitmq Capabilities::Messaging::Rabbitmq],
          }
        ),
        Kind.new(
          id: :storage,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "minio" => %w[capabilities/storage/minio Capabilities::Storage::Minio],
          }
        ),
        Kind.new(
          id: :mail,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "mailpit" => %w[capabilities/mail/mailpit Capabilities::Mail::Mailpit],
          }
        ),
        Kind.new(
          id: :discovery,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "consul" => %w[capabilities/discovery/consul Capabilities::Discovery::Consul],
          }
        ),
        Kind.new(
          id: :tls,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "mkcert" => %w[capabilities/tls/mkcert Capabilities::Tls::Mkcert],
          }
        ),
        Kind.new(
          id: :metrics,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "prometheus" => %w[capabilities/metrics/prometheus Capabilities::Metrics::Prometheus],
          }
        ),
        Kind.new(
          id: :dashboards,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "grafana" => %w[capabilities/dashboards/grafana Capabilities::Dashboards::Grafana],
          }
        ),
        Kind.new(
          id: :tracing,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "otel" => %w[capabilities/tracing/otel Capabilities::Tracing::Otel],
          }
        ),
        Kind.new(
          id: :tracing_backend,
          group: GROUPS[:capabilities],
          extension_name: nil,
          id_method: nil,
          contract: SERVICE,
          built_in: {
            "jaeger" => %w[capabilities/tracing_backend/jaeger Capabilities::TracingBackend::Jaeger],
          }
        ),
      ].freeze
    end
  end
end
