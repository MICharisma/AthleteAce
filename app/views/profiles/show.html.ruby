output_buffer << Phlex::HTML.render_in(self) do |html|
  concat(account_card "Your profile", "Your public identity across Athlete Ace." do
    concat ace_identity current_ace
    html.p(class: "account-hint") do
      html.plain "Fan since "
      concat current_ace.created_at.year
    end
    html.div(class: "account-links") do
      concat link_to "Edit profile", edit_profile_path
      concat link_to "Account settings", edit_ace_registration_path
    end
  end)
  html.section(class: "round-panel", "aria-labelledby": "profile-following-title") do
    html.h2(id: "profile-following-title", class: "profile-section-title") { "Following" }
    html.p(class: "round-caption") { "Followed players and teams help choose your Quick rounds." }
    if @follows.any?
      html.ul(class: "play-player-list") do
        @follows.each do |follow|
          html.li(id: (dom_id(follow)).to_s) do
            html.div do
              concat record_identity follow.followable
              html.p(class: "round-caption") { follow.followable_type }
            end
            concat render "follows/button", record: follow.followable
          end
        end
      end
      concat raw(@pagy.series_nav) if @pagy.pages > 1
    else
      html.p { "Follow a team or player from their page to find them here." }
      concat link_to "Browse teams and players", browse_path, class: "tool-link"
    end
  end
end
