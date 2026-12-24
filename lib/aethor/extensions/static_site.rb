# frozen_string_literal: true

require "pathname"

require_relative "errors"

module Aethor
  module Extensions
    # A directory of static files an extension asks aethor to serve in the stack, at its own subdomain of the
    # network domain. Built by the providers registered with {Extension#static_sites}.
    #
    # A site is in one of three states ({#state}): +:off+ when the extension offers it but it is not turned on
    # (+enabled: false+), +:not_built+ when it is on and its directory does not exist yet, and +:served+ otherwise.
    # Only a served site gets a service in the stack; the apps portal and the commands that show the portal list
    # every site with its state, and say the extension's hint for the step that moves it on. An extension that
    # returns no entry for a site (the person turned it off on purpose) has it shown nowhere.
    #
    # +display_name+ and +description+ say what the site is for people.
    class StaticSite < Data.define(:name, :subdomain, :directory, :display_name, :description, :enabled, :hints)
      LABEL = /\A[a-z][a-z0-9-]*\z/
      HINTS = [:off, :not_built].freeze
      DETAILS = { display_name: nil, description: nil, enabled: true, hints: {} }.freeze

      # @param name [String] how the site is called in the stack (+[a-z][a-z0-9-]*+)
      # @param subdomain [String] its host is +<subdomain>.<network domain>+ (+[a-z][a-z0-9-]*+)
      # @param directory [String] absolute path of the files to serve
      # @param details [Hash] optional: +display_name+ and +description+ (strings), +enabled+ (whether the site is
      #   turned on; true unless the extension says otherwise) and +hints+ (the step that moves the site on, for
      #   +:off+ and +:not_built+)
      # @raise [Error] when the name or the subdomain is not a label, the directory is not absolute, a detail is
      #   unknown or a hint is not one of {HINTS} with a non-empty text
      def initialize(name:, subdomain:, directory:, **details)
        verify(name, subdomain, directory)
        given = checked_details(details)
        super(
          name: name.to_s,
          subdomain: subdomain.to_s,
          directory: directory.to_s,
          display_name: given[:display_name],
          description: given[:description],
          enabled: given[:enabled] == true,
          hints: checked_hints(given[:hints]),
        )
      end

      # @return [Symbol] +:off+, +:not_built+ or +:served+
      def state
        return :off unless enabled
        return :not_built unless File.directory?(directory)

        :served
      end

      # @return [String, nil] the hint of the current state, when the extension gave one
      def hint
        hints[state]
      end

      private

      def verify(name, subdomain, directory)
        { name:, subdomain: }.each do |field, value|
          raise Error,
            "static site #{field} #{value.inspect} must match #{LABEL.source}" unless LABEL.match?(value.to_s)
        end
        return if Pathname.new(directory.to_s).absolute?

        raise Error, "static site directory #{directory.inspect} must be an absolute path"
      end

      def checked_details(details)
        details.each_key { |key| raise Error, "static site does not know #{key}" unless DETAILS.key?(key) }
        DETAILS.merge(details)
      end

      def checked_hints(hints)
        raise Error, "static site hints must be a mapping" unless hints.is_a?(Hash)

        hints.to_h { |key, text| checked_hint(key.to_s.to_sym, text) }.freeze
      end

      def checked_hint(key, text)
        raise Error, "static site hint #{key.inspect} must be one of #{HINTS.join(", ")}" unless HINTS.include?(key)
        unless text.is_a?(String) && !text.strip.empty?
          raise Error, "static site hint #{key} must be a non-empty text"
        end

        [key, text]
      end
    end
  end
end
