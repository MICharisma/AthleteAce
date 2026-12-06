require "rails_helper"

RSpec.describe Moderation::Policy do
  describe ".turnaround_target_for" do
    it "returns 24 hours for funded shout-outs" do
      expect(described_class.turnaround_target_for("ShoutOut")).to eq(24.hours)
    end

    it "returns 48 hours for proposal types and unknown fallbacks" do
      %w[Quest Achievement Highlight Spectrum UnknownType].each do |type|
        expect(described_class.turnaround_target_for(type)).to eq(48.hours)
      end
    end
  end

  it "keeps automated clearance, report auto-hiding, and auto-suspension disabled" do
    expect(described_class::AUTO_CLEARANCE_ENABLED).to be(false)
    expect(described_class::AUTO_HIDE_ON_REPORTS_ENABLED).to be(false)
    expect(described_class::AUTO_SUSPENSION_ENABLED).to be(false)
  end
end
