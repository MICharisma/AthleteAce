output_buffer << Phlex::HTML.render_in(self) do |html|
  own = current_ace && post.created_by_id == current_ace.id
  if post.live?
    html.section(id: "boost", class: "round-panel", aria: { labelledby: "shout-out-boost-title" }) do
      html.h2(id: "shout-out-boost-title", class: "profile-section-title") { t(".title") }
      if current_ace.nil?
        html.p { t(".sign_in_explainer") }
        concat link_to t(".sign_in"), new_ace_session_path, class: "game-button"
      elsif current_ace.active_posting_mute
        html.p(class: "round-caption") { t(".muted") }
      else
        html.p { t(own ? ".explainer_own" : ".explainer_other") }
        html.p(class: "round-caption") { t(".available_credit", amount: number_to_currency(available_cents / 100.to_d)) }
        concat render "shout_out_boosts/form", post: post, available_cents: available_cents, amount_label: t(".amount"), submit_label: t(".submit")
        concat link_to t(".add_credit"), wallet_path, class: "tool-link"
      end
    end
  end
end
