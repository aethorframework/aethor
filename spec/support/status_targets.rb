# frozen_string_literal: true

require "aethor/extensions/target"

# The targets an extension adds to +aethor status+, for the specs of its frame: one of the host with its own row, and
# one of the workspace that is a Compose service.
module StatusTargets
  REPORT = { state: :running, summary: "It runs", healthy: true }.freeze

  module_function

  # @param fields [Hash] +state+, +summary+ and +healthy+ of the report, the rest for its view
  # @return [Aethor::Extensions::TargetReport]
  def report(**fields)
    keys = REPORT.keys
    own = REPORT.merge(fields.slice(*keys))
    Aethor::Extensions::TargetReport.new(**own, view: Aethor::Extensions::TargetView.new(**fields.except(*keys)))
  end

  # @return [Array(String, Aethor::Extensions::TargetReport)] the edge of the host, healthy
  def edge
    ["edge", report(scope: :host, uptime: "Up 3 hours", image: "traefik:v3.7", ports: "80, 443")]
  end

  # @return [Array(String, Aethor::Extensions::TargetReport)] the docs site, the Compose service +docs+, current
  def docs
    ["docs", report(state: :current, service: "docs")]
  end

  # @return [Array(String, Aethor::Extensions::TargetReport)] the docs site, stale, with the command that fixes it
  def stale_docs
    [
      "docs",
      report(
        state: :stale,
        summary: "The docs are stale.",
        healthy: false,
        service: "docs",
        fix: "aethor rebuild docs",
      ),
    ]
  end
end
