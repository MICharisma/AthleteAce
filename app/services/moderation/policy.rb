module Moderation
  # Internal moderation policy constants and turnaround benchmarks.
  # Turnaround targets are internal benchmarks only and are not public SLAs.
  module Policy
    QUEUE_TYPES = {
      "Quest" => Quest,
      "Achievement" => Achievement,
      "Highlight" => Highlight,
      "Spectrum" => Spectrum,
      "ShoutOut" => ShoutOut
    }.freeze

    TURNAROUND_TARGETS = {
      "ShoutOut" => 24.hours,
      "Quest" => 48.hours,
      "Achievement" => 48.hours,
      "Highlight" => 48.hours,
      "Spectrum" => 48.hours
    }.freeze

    DEFAULT_TURNAROUND_TARGET = 48.hours
    MUTE_DURATIONS_HOURS = [ 24, 168, 720 ].freeze
    AUTO_CLEARANCE_ENABLED = false
    AUTO_HIDE_ON_REPORTS_ENABLED = false
    AUTO_SUSPENSION_ENABLED = false

    def self.turnaround_target_for(type)
      TURNAROUND_TARGETS.fetch type.to_s, DEFAULT_TURNAROUND_TARGET
    end
  end
end
