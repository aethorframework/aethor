# frozen_string_literal: true

require "i18n"

module Aethor
  module Presenters
    module Local
      # One container of +compose ps --format json+, as the columns of the status table show it, with its labels.
      StackContainer = Data.define(
        :name,
        :service,
        :image,
        :command,
        :created,
        :status,
        :state,
        :health,
        :ports,
        :labels,
      ) do
        class << self
          # @param data [Hash] one container of the JSON
          # @return [StackContainer]
          def from_json(data)
            new(
              name: data["Name"].to_s,
              service: data["Service"].to_s,
              image: image_label(data["Image"].to_s),
              command: data["Command"].to_s.delete_prefix('"').delete_suffix('"'),
              created: (data["RunningFor"] || data["CreatedAt"]).to_s,
              status: data["Status"].to_s,
              state: data["State"].to_s,
              health: data["Health"].to_s,
              ports: ports(data["Publishers"]),
              labels: data["Labels"],
            )
          end

          # @param image [String] the image of a container: a name and tag, or +sha256:<id>+ for one built here
          # @return [String] the name and tag as they are; +built <the first 8 of the id>+ for a local build
          def image_label(image)
            id = image.delete_prefix("sha256:")
            id == image ? image : I18n.t("presenters.local.stack_container.built", id: id[0, 8])
          end

          private

          # The published ports as they read in the table: +5433→5432+, and +3000+ when it is not published.
          # IPv4 and IPv6 publish the same port twice; one entry says it.
          def ports(publishers)
            Array(publishers).map { |publisher| port(publisher) }.uniq.join(", ")
          end

          def port(publisher)
            published, target = publisher.values_at("PublishedPort", "TargetPort").map(&:to_i)
            label = published.zero? ? target.to_s : "#{published}→#{target}"
            publisher["Protocol"] == "udp" ? "#{label}/udp" : label
          end
        end

        # @param titles [Array<String>] the titles of the columns of the table
        # @return [Array<String>] what each column shows for this container
        def cells(titles)
          titles.map { |title| public_send(title.downcase.to_sym) }
        end

        # @param titles [Array<String>] the titles of the columns of the table
        # @return [Array<Symbol>] the role of the palette that colors each column: Ice for the names, the
        #   color of the state for the status, Fog for the rest
        def roles(titles)
          titles.map do |title|
            case title
            when "STATUS" then status_role
            when "NAME", "SERVICE" then :strong
            else :muted
            end
          end
        end

        # @return [Boolean] whether it runs
        def running? = state == "running"

        # @return [Symbol] the led of its row in +aethor status+: +:off+ while it is stopped, else the role of its state
        #   (+:ok+, +:warning+ or +:error+)
        def led = %w[exited created paused].include?(state) ? :off : status_role

        private

        # @return [Symbol] the role of the palette that colors the state: mint, amber or coral
        def status_role
          return :error if health == "unhealthy" || %w[restarting exited dead removing].include?(state)

          health == "starting" || state != "running" ? :warning : :ok
        end
      end
    end
  end
end
