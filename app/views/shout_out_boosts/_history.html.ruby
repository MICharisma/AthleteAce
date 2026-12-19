output_buffer << Phlex::HTML.render_in(self) do |html|
  if boosts.any?
    html.section(class: "round-panel", aria: { labelledby: "shout-out-boosts-title" }) do
      html.h2(id: "shout-out-boosts-title", class: "profile-section-title") { t(owner ? ".title_owner" : ".title_booster") }
      html.ol(class: "shout-out-boost-history") do
        boosts.each do |boost|
          html.li(data: { boost: boost.status }) do
            html.strong { number_to_currency(boost.amount_cents / 100.to_d) }
            html.whitespace
            html.span(class: "shout-out-booster") { boost.booster_id == current_ace.id ? t(".you") : boost.booster.public_name } if owner
            html.time(datetime: boost.created_at.iso8601) { l(boost.created_at, format: :long) }
            case boost.status
            when "refunded"
              html.span { t(".refunded") }
            when "cancelled"
              html.span { t(".cancelled", amount: number_to_currency(boost.returned_cents / 100.to_d), count: boost.views_since) }
            else
              html.span { t(".views_since", count: boost.views_since) }
              if owner
                returned = number_to_currency(boost.remaining_cents / 100.to_d)
                concat button_to t(".cancel", amount: returned), shout_out_shout_out_boost_path(boost.shout_out, boost), method: :delete, class: "tool-button",
                  form: { data: { turbo_confirm: t(boost.remaining_cents < boost.amount_cents ? ".confirm_partly_used" : ".confirm_unused",
                    boost: number_to_currency(boost.amount_cents / 100.to_d), amount: returned, name: boost.booster.public_name) } }
              end
            end
          end
        end
      end
    end
  end
end
