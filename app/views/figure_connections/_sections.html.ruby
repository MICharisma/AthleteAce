output_buffer << Phlex::HTML.render_in(self) do |html|
  [ [ "businesses", "Businesses", business_ties, "business_card" ],
    [ "practices", "Practices", practice_ties, "practice_card" ],
    [ "values", "Values and wisdom", statements, "statement_card" ] ].each do |anchor, title, claims, card|
    next if claims.empty?
    html.section(class: "round-panel", id: anchor.to_s, "aria-labelledby": "#{anchor}-title") do
      html.h2(id: "#{anchor}-title", class: "profile-section-title") { title }
      html.div(class: "connection-cards") do
        claims.each do |claim|
          concat render "figure_connections/#{card}", claim: claim
        end
      end
    end
  end
end
