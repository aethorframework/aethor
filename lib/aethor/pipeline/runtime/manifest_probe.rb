# frozen_string_literal: true

require "json"
require "net/http"
require "openssl"
require "socket"
require "uri"
require_relative "image_reference"

module Aethor
  module Pipeline
    module Runtime
      # Asks an image's registry whether its manifest exists, over the OCI distribution API.
      #
      # Sends +HEAD /v2/<repository>/manifests/<reference>+ and, when the registry answers with a
      # +Bearer+ challenge, fetches an anonymous pull token from the challenge's realm and retries.
      # This works with every registry that follows the distribution spec (the public registries, GHCR, Quay,
      # a private registry) and answers in about a second, where the runtime's +manifest inspect+ can
      # take twenty.
      class ManifestProbe
        # Seconds to wait to open a connection or read an answer.
        TIMEOUT = 5
        # The manifest types of the OCI image specification, asked for when the runtime names no others.
        OCI_TYPES = %w[
          application/vnd.oci.image.index.v1+json
          application/vnd.oci.image.manifest.v1+json
        ].freeze
        NETWORK_ERRORS = [
          IOError,
          SocketError,
          SystemCallError,
          Timeout::Error,
          OpenSSL::SSL::SSLError,
          JSON::ParserError,
          URI::Error,
        ].freeze
        STATUSES = {
          "200" => :remote,
          "404" => :missing,
          "401" => :credentials_required,
          "403" => :credentials_required,
        }.freeze

        # What the registry answered.
        #
        # * +:remote+: the manifest exists.
        # * +:missing+: the repository or tag does not exist.
        # * +:credentials_required+: the registry needs credentials this probe does not have.
        # * +:unknown+: the registry could not be asked; +reason+ says why.
        Answer = Data.define(:status, :reason) do
          # @return [String, nil] the reason, unless the manifest exists
          def explanation
            reason unless status == :remote
          end
        end

        class << self
          # @param image [String]
          # @param registry [ImageRegistry, nil] the runtime's registry ({HostHooks#image_registry})
          # @return [Answer]
          def call(image, registry: nil)
            new(ImageReference.parse(image, registry:), accept: registry&.manifest_types || OCI_TYPES).answer
          end

          # @param response [Net::HTTPResponse]
          # @return [Boolean] whether the registry asks for a Bearer token
          def challenged?(response)
            response.code == "401" && response["www-authenticate"].to_s.start_with?("Bearer ")
          end

          # @param challenge [String] +WWW-Authenticate+ header of a Bearer challenge
          # @return [String, nil] anonymous token from the challenge's realm
          def fetch_token(challenge)
            params = challenge.delete_prefix("Bearer ").scan(/(\w+)="([^"]*)"/).to_h
            uri = URI(params.delete("realm").to_s)
            uri.query = URI.encode_www_form(params)
            body = JSON.parse(send_request(uri, Net::HTTP::Get.new(uri)).body.to_s)
            body["token"] || body["access_token"]
          end

          # @param uri [URI::Generic]
          # @param request [Net::HTTPRequest]
          # @return [Net::HTTPResponse]
          def send_request(uri, request)
            Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: TIMEOUT, read_timeout: TIMEOUT) do |http|
              http.request(request)
            end
          end

          # @param response [Net::HTTPResponse]
          # @return [Answer]
          def answer_for(response)
            code = response.code
            Answer.new(status: STATUSES.fetch(code, :unknown), reason: "HTTP #{code}")
          end
        end

        # @param reference [ImageReference]
        # @param accept [Array<String>] the manifest media types to ask for
        def initialize(reference, accept: OCI_TYPES)
          @reference = reference
          @accept = accept.join(", ")
        end

        # @return [Answer]
        def answer
          host = @reference.host
          return Answer.new(status: :unknown, reason: "no registry for #{@reference.repository}") unless host

          self.class.answer_for(head_with_token)
        rescue *NETWORK_ERRORS => error
          Answer.new(status: :unknown, reason: "#{host}: #{error.message}")
        end

        private

        def head_with_token
          probe = self.class
          response = head
          return response unless probe.challenged?(response)

          head(probe.fetch_token(response["www-authenticate"]))
        end

        def head(token = nil)
          reference = @reference
          request = Net::HTTP::Head.new(reference.manifest_path, "Accept" => @accept)
          request["Authorization"] = "Bearer #{token}" if token
          self.class.send_request(URI("https://#{reference.host}"), request)
        end
      end
    end
  end
end
