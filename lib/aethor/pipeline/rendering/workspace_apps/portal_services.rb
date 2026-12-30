# frozen_string_literal: true

require_relative "../../../workspace/apps/ruby_version"
require_relative "../../../workspace/apps/service_manifest"

module Aethor
  module Pipeline
    module Rendering
      module WorkspaceApps
        # The microservices of the apps portal as the model lists them: what a page says about each one and what it
        # can open.
        module PortalServices
          KIND = "service"
          LANGUAGE = "Ruby"
          LANGUAGE_ICON = "lang-ruby"

          module_function

          # @param entry [Aethor::Config::Entries::Repository] a repository of the workspace
          # @param host [String] the host the service answers at, HTML-escaped
          # @param copy [#escape, #fetch] the escaped words of the page
          # @return [Hash] the +kind+, +icon+, +language+, +url+, +check+ and +details+ of the service
          def fields(entry, host, copy:)
            settings = Aethor::Workspace::Apps::ServiceManifest.read(entry.absolute_path).settings
            check = copy.escape("GET #{settings.health}")
            {
              kind: KIND,
              icon: LANGUAGE_ICON,
              language: language(entry, copy:),
              url: "https://#{host}",
              check:,
              details: [
                [copy.fetch(:detail_port), settings.port.to_s],
                [copy.fetch(:detail_health), check],
              ],
            }
          end

          # @param entry [Aethor::Config::Entries::Repository]
          # @param copy [#escape]
          # @return [Hash] the +name+, escaped +version+ (nil when the checkout pins none) and +icon+ of its language
          def language(entry, copy:)
            version = Aethor::Workspace::Apps::RubyVersion.read(entry.absolute_path)
            { name: LANGUAGE, version: version && copy.escape(version), icon: LANGUAGE_ICON }
          end
        end
      end
    end
  end
end
