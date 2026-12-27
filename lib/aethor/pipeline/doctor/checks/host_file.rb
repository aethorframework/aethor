# frozen_string_literal: true

require_relative "../../../adapters/registry"
require_relative "../../../config/host_file"
require_relative "../../../support/locale/active"
require_relative "base"

module Aethor
  module Pipeline
    module Doctor
      module Checks
        # Checks the host's file ({Config::HostFile}): that it exists, that aethor can read it, that it holds only the
        # host's choices, and that each choice names something aethor has (an adapter of the kind, a locale it ships).
        class HostFile
          SCOPE = "pipeline.doctor.checks.host_file"
          # The adapter kind each choice names; +dns+ names no adapter.
          KINDS = {
            "runtime" => :runtime,
            "runtime_manager" => :runtime_managers,
            "package_manager" => :package_managers,
            "vcs" => :vcs,
            "hook_manager" => :hook_managers,
            "ingress" => :ingress,
            "tls" => :tls,
            "static_hosting" => :static_hosting,
          }.freeze

          class << self
            # @return [Symbol]
            def id
              :host_file
            end

            # @return [Symbol]
            def section = :machine

            # @return [Finding]
            def call
              check(::Aethor::Config::HostFile.default)
            end

            # @param choices [Hash{String => Object}]
            # @return [Array<String>] each choice that names nothing aethor has
            def unserved(choices)
              choices.filter_map do |key, value|
                name = value.is_a?(Hash) ? value["adapter"] : value
                "#{key}: #{name}" unless served?(key, name.to_s)
              end
            end

            private

            def check(file)
              return missing(file) unless file.exists?

              findings_for(file.load)
            rescue ::Aethor::Config::HostFile::Invalid => error
              Base.error(id, error.message, I18n.t("#{SCOPE}.fix", path: file.path))
            end

            def missing(file)
              Base.warning(id, I18n.t("#{SCOPE}.missing"), I18n.t("#{SCOPE}.init", file: File.basename(file.path)))
            end

            def findings_for(choices)
              unknown = choices.keys - ::Aethor::Config::HostFile::KEYS
              wrong = unserved(choices.slice(*::Aethor::Config::HostFile::KEYS))
              return Base.error(id, I18n.t("#{SCOPE}.unserved", choices: wrong.join(", "))) unless wrong.empty?
              return Base.warning(id, I18n.t("#{SCOPE}.unknown", keys: unknown.join(", "))) unless unknown.empty?

              Base.ok(id, I18n.t("#{SCOPE}.ok"), note: I18n.t("#{SCOPE}.note"))
            end

            def served?(key, name)
              return ::Aethor::Support::Locale::Active.available_locales.include?(name) if key == "locale"
              return true unless KINDS.key?(key)

              ::Aethor::Adapters::Registry.ids(KINDS.fetch(key)).include?(name)
            end
          end
        end
      end
    end
  end
end
