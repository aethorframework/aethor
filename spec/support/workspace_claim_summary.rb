# frozen_string_literal: true

# Claims as the specs of {Aethor::Pipeline::Runtime::WorkspaceClaims} and its locks write them.
module WorkspaceClaimSummary
  module_function

  # @return [Aethor::Pipeline::Runtime::WorkspaceLock::Claim]
  def claim(*) = Aethor::Pipeline::Runtime::WorkspaceLock::Claim.of(*)

  # @param claims [Array<Aethor::Pipeline::Runtime::WorkspaceLock::Claim>]
  # @return [Array<Array>] each one's level, service and mode
  def summary(claims) = claims.map { |item| [item.level, item.name, item.mode] }
end
