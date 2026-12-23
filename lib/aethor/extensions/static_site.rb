# frozen_string_literal: true

require "pathname"

require_relative "errors"

module Aethor
  module Extensions
    # A directory of static files an extension asks aethor to serve in the stack, at its own subdomain of the
    # network domain. Built by the providers registered with {Extension#static_sites}.
    #
    # +display_name+ and +description+ say what the site is for people; aethor does not use them yet.
    class StaticSite < Data.define(:name, :subdomain, :directory, :display_name, :description)
      LABEL = /\A[a-z][a-z0-9-]*\z/

      # @param name [String] how the site is called in the stack (+[a-z][a-z0-9-]*+)
      # @param subdomain [String] its host is +<subdomain>.<network domain>+ (+[a-z][a-z0-9-]*+)
      # @param directory [String] absolute path of the files to serve
      # @param display_name [String, nil]
      # @param description [String, nil]
      # @raise [Error] when the name or the subdomain is not a label or the directory is not absolute
      def initialize(name:, subdomain:, directory:, display_name: nil, description: nil)
        verify(name, subdomain, directory)
        super(name: name.to_s, subdomain: subdomain.to_s, directory: directory.to_s, display_name:, description:)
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
    end
  end
end
