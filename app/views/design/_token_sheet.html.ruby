output_buffer << Phlex::HTML.render_in(self) do |html|
  html.section(id: "#{theme}_token_sheet", data: { theme: theme }, aria: { label: "#{theme.capitalize} theme" },
    class: "flex flex-col gap-8 rounded-panel bg-ground p-6 text-ink") do
    html.header(class: "flex items-center justify-between gap-4") do
      html.span(class: "font-display text-display uppercase") { theme.capitalize }
      html.whitespace
      html.span(class: "rounded-full bg-surface-3 px-2.5 py-1 font-mono text-xs [display:none] dark:inline") { "dark: variant on" }
      html.whitespace
      html.span(class: "rounded-full bg-surface-3 px-2.5 py-1 font-mono text-xs dark:hidden") { "dark: variant off" }
    end
    concat(token_section "Type" do
      concat type_sample "Know every name", "font-display text-display-lg uppercase", "Display · Big Shoulders 800 · 64px"
      concat type_sample "Team Match", "font-display text-display uppercase", "Display · Big Shoulders 800 · 30px"
      concat type_sample "Active quests", "font-display text-section uppercase", "Section · Big Shoulders 800 · 20px"
      concat type_sample "Moderation queue", "text-title", "Tool title · Instrument Sans 600 · 24px"
      concat type_sample "Every answer is a game attempt. Every miss comes back tomorrow.", "text-body",
        "Body · Instrument Sans 500 · 15px / 1.45"
      concat type_sample "Accuracy · 7 days", "text-eyebrow uppercase text-ink-3", "Eyebrow · Instrument Sans 700 · 11px"
      concat type_sample "82% · 214 · 6", "font-display text-display-lg tabular-nums", "Numbers · Big Shoulders"
      concat type_sample "v2026.09.3 · $9,537.00 · 1h 12m", "font-mono text-sm", "Mono · JetBrains Mono"
    end)
    DesignHelper::COLOR_TOKENS.each do |group, tokens|
      concat(token_section group do
        concat swatch_grid tokens
      end)
    end
    concat(token_section "Sides" do
      html.div(class: "grid grid-cols-2 gap-3 sm:grid-cols-4") { safe_join DesignHelper::SIDES.map { |side, label| side_sample side, label } }
    end)
    concat(token_section "Entity families" do
      concat safe_join DesignHelper::ENTITY_FAMILIES.map { |family, models| entity_family_row family, models }
    end)
    concat(token_section "Radii and shadows" do
      html.div(class: "flex flex-wrap items-end gap-4") do
        concat radius_sample "rounded-md", "md · 6"
        concat radius_sample "rounded-lg", "lg · 8"
        concat radius_sample "rounded-tool", "tool · 12"
        concat radius_sample "rounded-card", "card · 16"
        concat radius_sample "rounded-panel", "panel · 22"
        concat radius_sample "rounded-full", "full · pill"
      end
      html.div(class: "flex flex-wrap items-center gap-6 pt-2") do
        html.span(class: "rounded-card bg-surface px-5 py-4 font-mono text-xs shadow-card") { "shadow-card" }
        html.whitespace
        html.span(class: "rounded-[14px] border-2 border-edge bg-accent px-5 py-3 font-display text-section uppercase text-on-accent shadow-press") { "Quick round" }
        html.whitespace
        html.span(class: "rounded-tool border-2 border-edge bg-accent px-4 py-2 font-mono text-xs text-on-accent shadow-press-sm") { "shadow-press-sm" }
      end
    end)
  end
end
