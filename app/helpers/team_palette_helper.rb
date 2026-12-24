module TeamPaletteHelper
  def team_palette_style(primary, text, secondary = nil, prefix: "team")
    ink = TeamPalette.accessible_text_color(primary, text)
    return unless ink

    style = "--#{prefix}-color: #{primary}; --#{prefix}-ink: #{ink};"
    style += " --#{prefix}-secondary: #{secondary};" if TeamPalette.valid_color?(secondary)
    style
  end
end
