require "rails_helper"

RSpec.describe TeamPaletteHelper, type: :helper do
  it "keeps readable stored text colors and includes valid secondary colors" do
    expect(TeamPalette).not_to receive(:text_color)
    expect(helper.team_palette_style("#006BB6", "#FFFFFF", "#F58426")).to eq(
      "--team-color: #006BB6; --team-ink: #FFFFFF; --team-secondary: #F58426;")
  end

  it "clamps unreadable stored white text on bright colors to dark ink" do
    expect(helper.team_palette_style("#FF5A36", "#FFFFFF")).to eq(
      "--team-color: #FF5A36; --team-ink: #131418;")
  end

  it "uses the neutral fallback for incomplete old snapshots and rejects unsafe CSS values" do
    expect(helper.team_palette_style("#FFFFFF", nil)).to be_nil
    expect(helper.team_palette_style("red; display:none", "#FFFFFF")).to be_nil
    expect(helper.team_palette_style("#FFFFFF", "#131418", "invalid")).to eq(
      "--team-color: #FFFFFF; --team-ink: #131418;")
  end
end
