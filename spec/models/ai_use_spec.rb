require "rails_helper"

RSpec.describe AiUse do
  it "stores each metered use for the person it served, failures included" do
    actor = create(:ace)
    LoudSpeakingModule.meter(actor: actor, feature: :moderation_recommendations, model: "jev-1.13.0", input_tokens: 2000, output_tokens: 4, latency_ms: 950)
    LoudSpeakingModule.meter(actor: actor, feature: :moderation_recommendations, model: "jev-1.13.0", latency_ms: 12_000, error: "Timeout::Error")

    expect(AiUse.where(actor: actor).order(:created_at).map { it.attributes.values_at("feature", "model", "input_tokens", "output_tokens", "latency_ms", "estimated_usd", "error") }).to eq([
      [ "moderation_recommendations", "jev-1.13.0", 2000, 4, 950, BigDecimal("0.000084"), nil ],
      [ "moderation_recommendations", "jev-1.13.0", nil, nil, 12_000, nil, "Timeout::Error" ]
    ])
    expect(AiUse.first).to be_readonly
  end
end
