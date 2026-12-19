output_buffer << Phlex::HTML.render_in(self) do |html|
  content_for :title, @ace.public_name
  html.div(class: "moderation-page people-page") do
    concat link_to "Back to people", admin_people_path, class: "tool-link"
    html.header(class: "browse-header") do
      html.div do
        html.p(class: "eyebrow") { "Admin · People" }
        html.h1(class: "page-title") { @ace.public_name }
        concat ace_identity @ace
        html.p { @ace.email }
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Account" }
      html.p do
        concat @ace.role.titleize
        html.plain " · "
        concat @ace.suspended? ? "Suspended" : @ace.confirmed? ? "Sign-in enabled" : "Email confirmation required"
        html.plain " · Joined "
        concat l @ace.created_at.to_date, format: :long
      end
      html.p do
        concat pluralize @submission_count, "submission"
        html.plain " · "
        concat number_to_currency @spent_cents.to_i / 100.to_d
        html.plain " net credit spent · "
        concat pluralize @warning_count, "warning"
      end
      if @active_mute
        html.p do
          html.plain "Posting muted until "
          concat l @active_mute.ends_at, format: :long
          html.plain "."
        end
      end
      concat link_to "View as moderator", ace_profile_path(@ace, side: "mod"), class: "tool-button"
      html.p(class: "round-caption") { "Opens the moderator profile with your own permissions." }
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Wallet credit" }
      html.p do
        concat number_to_currency @ace.credit_account&.available_cents.to_i / 100.to_d
        html.plain " available"
      end
      concat(form_with url: credit_grants_admin_person_path(@ace), namespace: "credit_grant", class: "people-actions" do |form|
        concat form.hidden_field :request_key, value: SecureRandom.uuid
        html.div do
          concat form.label :amount, "Amount (USD)"
          concat form.number_field :amount, min: "0.01", step: "0.01", required: true, class: "account-input"
        end
        html.div do
          concat form.label :reason, "Grant reason"
          concat form.text_area :reason, required: true, maxlength: 2000, class: "moderation-reason"
        end
        concat form.submit "Grant credit", class: "tool-button"
      end)
      if @credit_grants.any?
        html.h3 { "Recent grants" }
        html.ul(class: "wallet-history") do
          @credit_grants.each do |grant|
            html.li do
              html.strong { number_to_currency grant.amount_cents / 100.to_d }
              html.plain " · "
              concat grant.actor&.public_name || "Deleted admin"
              html.plain " · "
              concat l grant.created_at, format: :long
              html.p { grant.reason }
            end
          end
        end
      end
    end
    if @ace.id == current_ace.id
      html.section(class: "round-panel") do
        html.p { "Another admin must change your role or account access." }
      end
    else
      html.section(class: "round-panel") do
        html.h2(class: "profile-section-title") { "Manage account" }
        concat(form_with url: admin_person_path(@ace), method: :patch, namespace: "account_action", class: "people-actions" do |form|
          concat form.hidden_field :version, value: @ace.account_version
          concat form.hidden_field :request_key, value: SecureRandom.uuid
          html.div do
            concat form.label :role, "Role"
            concat form.select :role, options_for_select([["Fan", "fan"], ["Moderator", "moderator"], ["Admin", "admin"]], @ace.role), {}, class: "account-input"
          end
          html.p(class: "round-caption") { "Moderators review submissions and manage fan posting. Admins also manage roles, sports data and money." }
          html.div do
            concat form.label :reason, "Action reason"
            concat form.text_area :reason, required: true, maxlength: 2000, class: "moderation-reason"
          end
          html.div do
            concat form.label :current_password, "Your current password"
            concat form.password_field :current_password, required: true, autocomplete: "current-password", class: "account-input"
          end
          html.div(class: "page-actions") do
            concat form.button "Save role", name: :account_action, value: "role", class: "tool-button"
            concat form.button @ace.suspended? ? "Reactivate account" : "Suspend account", name: :account_action, value: @ace.suspended? ? "reactivate" : "suspend", class: "tool-button"
            concat form.button "Send password reset", name: :account_action, value: "password_reset", class: "tool-button"
          end
          html.p(class: "round-caption") { "Suspension blocks sign-in and revokes existing sessions. Content, credit and payment history stay intact. Password resets run as background jobs and do not reactivate suspended accounts. Reversing a role change requires a new audited action." }
        end)
      end
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Account action history" }
      if @actions.empty?
        html.p { "No recorded account actions." }
      end
      html.ul(class: "wallet-history") do
        @actions.each do |action|
          html.li do
            html.strong { action.action.humanize }
            html.plain " · "
            concat action.actor ? ace_identity(action.actor) : "Deleted admin"
            html.plain " · "
            concat l action.created_at, format: :long
            html.p { action.reason }
            html.p(class: "round-caption") do
              concat action.before_state["role"].titleize
              html.plain ", "
              concat action.before_state["suspended"] ? "suspended" : "active"
              html.plain " → "
              concat action.after_state["role"].titleize
              html.plain ", "
              concat action.after_state["suspended"] ? "suspended" : "active"
            end
          end
        end
      end
      concat raw(@actions_pagy.series_nav) if @actions_pagy.pages > 1
    end
    html.section(class: "round-panel") do
      html.h2(class: "profile-section-title") { "Sign-in activity" }
      html.p(class: "round-caption") { "Events start when this feature is installed. IP addresses and reported browser details are recorded without location lookup. Failed attempts for unknown accounts are not retained." }
      if @events.empty?
        html.p { "No sign-in events recorded yet." }
      end
      html.ul(class: "wallet-history") do
        @events.each do |event|
          html.li do
            html.strong { event.outcome == "success" ? "Signed in" : "Failed sign-in" }
            html.plain " · "
            concat l event.created_at, format: :long
            html.p { event.ip_address.presence || "IP unavailable" }
            html.p(class: "round-caption") { event.user_agent.presence || "Browser unavailable" }
          end
        end
      end
      concat raw(@events_pagy.series_nav) if @events_pagy.pages > 1
    end
  end
end
