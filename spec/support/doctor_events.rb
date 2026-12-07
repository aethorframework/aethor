# frozen_string_literal: true

# Records doctor observer events as +[event, check id]+ pairs.
class DoctorEvents
  # @param events [Array]
  def initialize(events)
    @events = events
  end

  # @param id [Symbol]
  # @return [void]
  def started(id) = @events << [:started, id]

  # @param finding [Aethor::Pipeline::Doctor::Finding]
  # @return [void]
  def finished(finding) = @events << [:finished, finding.id]
end

# Builds stand-in doctor check classes.
module CheckDoubles
  class << self
    # @param id [Symbol]
    # @return [Class] a check whose +call+ returns an ok finding
    def passing(id)
      Class.new do
        define_singleton_method(:id) { id }
        define_singleton_method(:call) { Aethor::Pipeline::Doctor::Checks::Base.ok(id, "ok") }
      end
    end
  end
end

# Builds doctor reports for specs.
module DoctorReports
  module_function

  # @param findings [Array<Aethor::Pipeline::Doctor::Finding>]
  # @return [Aethor::Pipeline::Doctor::Report]
  def of(*findings)
    Aethor::Pipeline::Doctor::Report.new(findings:)
  end
end

# Findings the doctor specs share.
module DoctorFindings
  module_function

  # @return [Module] the finding builders
  def base = Aethor::Pipeline::Doctor::Checks::Base

  # @return [Aethor::Pipeline::Doctor::Finding] a passing images check with a note
  def images = base.ok(:images, "All 4 images in aethor.lock are available", note: "4 images available")

  # @return [Aethor::Pipeline::Doctor::Finding] a missing lock, which the fix writes
  def missing_lock
    base.warning(:lock, "aethor.lock does not exist yet", repairs: [:write_lock]).with(section: :machine)
  end

  # @return [Aethor::Pipeline::Doctor::Finding] an untrusted CA, which the fix trusts
  def untrusted_ca = base.warning(:tls_ca, "CA not trusted", repairs: [:trust_ca]).with(section: :machine)
end
