# frozen_string_literal: true

require "aethor/presenters/local/status_row"

# Helpers of the specs of the frame of +aethor status+: containers and rows from the JSON of compose, and the text of
# lines without their colors.
module StatusRows
  ESCAPES = /\e\[[0-9;]*m/
  # The header of the workspace of the specs, but for the host's address.
  HEADER = { workspace: "kataxna", profile: "default", workspace_url: "https://kataxna.localhost/" }.freeze
  # The columns of a brief frame, after the first.
  TITLES = %w[STATUS IMAGE PORTS].freeze

  module_function

  # @param data [Hash] one container as +compose ps --format json+ prints it
  # @return [Aethor::Presenters::Local::StackContainer]
  def container(data) = Aethor::Presenters::Local::StackContainer.from_json(data)

  # @param data [Hash]
  # @param titles [Array<String>] the columns after the first
  # @return [Aethor::Presenters::Local::StatusRow]
  def row(data, titles) = Aethor::Presenters::Local::StatusRow.of_container(container(data), titles)

  # @param lines [Array<String>]
  # @return [Array<String>] the lines without their escape codes
  def plain(lines) = lines.map { |line| line.gsub(ESCAPES, "") }
end
