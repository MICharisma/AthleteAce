# frozen_string_literal: true

class Admin::PersonPage < Admin::Page
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :l
  register_value_helper :options_for_select
  register_output_helper :ace_identity

  def initialize(ace)
    @ace = ace
  end

  def identity
    link_to "Back to people", admin_people_path, class: "tool-link"
    heading @ace.public_name, eyebrow: "Admin · People" do
      ace_identity @ace
      p { @ace.email }
    end
  end

  def account(submissions:, spent_cents:, warnings:, mute:)
    render RoundPanel.new("Account") do
      p { "#{@ace.role.titleize} · #{access_status} · Joined #{l @ace.created_at.to_date, format: :long}" }
      p { "#{pluralize submissions, 'submission'} · #{usd spent_cents.to_i} net credit spent · #{pluralize warnings, 'warning'}" }
      p { "Posting muted until #{l mute.ends_at, format: :long}." } if mute
      link_to "View as moderator", ace_profile_path(@ace, side: "mod"), class: "tool-button"
      p(class: "round-caption") { "Opens the moderator profile with your own permissions." }
    end
  end

  def wallet(grants)
    render RoundPanel.new("Wallet credit") do
      p { "#{usd @ace.credit_account&.available_cents.to_i} available" }
      grant_form
      recent_grants grants if grants.any?
    end
  end

  def manage_access(current_ace)
    if @ace == current_ace
      section(class: "round-panel") { p { "Another admin must change your role or account access." } }
    else
      render(RoundPanel.new("Manage account")) { access_form }
    end
  end

  def action_history(actions, pagy)
    render RoundPanel.new("Account action history") do
      render AccountHistory.new(actions, empty: "No recorded account actions.", pagy: pagy) do |action|
        strong { action.action.humanize }
        plain " · "
        action.actor ? ace_identity(action.actor) : plain("Deleted admin")
        plain " · #{l action.created_at, format: :long}"
        p { action.reason }
        p(class: "round-caption") { "#{account_state action.before_state} → #{account_state action.after_state}" }
      end
    end
  end

  def sign_ins(events, pagy)
    render RoundPanel.new("Sign-in activity") do
      p(class: "round-caption") { "Events start when this feature is installed. IP addresses and reported browser details are recorded without location lookup. Failed attempts for unknown accounts are not retained." }
      render AccountHistory.new(events, empty: "No sign-in events recorded yet.", pagy: pagy) do |event|
        strong { event.outcome == "success" ? "Signed in" : "Failed sign-in" }
        plain " · #{l event.created_at, format: :long}"
        p { event.ip_address.presence || "IP unavailable" }
        p(class: "round-caption") { event.user_agent.presence || "Browser unavailable" }
      end
    end
  end

  private

  def access_status
    return "Suspended" if @ace.suspended?

    @ace.confirmed? ? "Sign-in enabled" : "Email confirmation required"
  end

  def account_state(state)
    "#{state['role'].titleize}, #{state['suspended'] ? 'suspended' : 'active'}"
  end

  def recent_grants(grants)
    h3 { "Recent grants" }
    render AccountHistory.new(grants) do |grant|
      strong { usd grant.amount_cents }
      plain " · #{grant.actor&.public_name || 'Deleted admin'} · #{l grant.created_at, format: :long}"
      p { grant.reason }
    end
  end

  def grant_form
    form_with url: credit_grants_admin_person_path(@ace), namespace: "credit_grant", class: "people-actions" do |form|
      form.hidden_field :request_key, value: SecureRandom.uuid
      div do
        form.label :amount, "Amount (USD)"
        form.number_field :amount, min: "0.01", step: "0.01", required: true, class: "account-input"
      end
      reason form, "Grant reason"
      form.submit "Grant credit", class: "tool-button"
    end
  end

  def access_form
    form_with url: admin_person_path(@ace), method: :patch, namespace: "account_action", class: "people-actions" do |form|
      form.hidden_field :version, value: @ace.account_version
      form.hidden_field :request_key, value: SecureRandom.uuid
      div do
        form.label :role, "Role"
        form.select :role, options_for_select([ [ "Fan", "fan" ], [ "Moderator", "moderator" ], [ "Admin", "admin" ] ], @ace.role), {}, class: "account-input"
      end
      p(class: "round-caption") { "Moderators review submissions and manage fan posting. Admins also manage roles, sports data and money." }
      reason form, "Action reason"
      div do
        form.label :current_password, "Your current password"
        form.password_field :current_password, required: true, autocomplete: "current-password", class: "account-input"
      end
      div(class: "page-actions") do
        form.button "Save role", name: :account_action, value: "role", class: "tool-button"
        form.button @ace.suspended? ? "Reactivate account" : "Suspend account", name: :account_action, value: @ace.suspended? ? "reactivate" : "suspend", class: "tool-button"
        form.button "Send password reset", name: :account_action, value: "password_reset", class: "tool-button"
      end
      p(class: "round-caption") { "Suspension blocks sign-in and revokes existing sessions. Content, credit and payment history stay intact. Password resets run as background jobs and do not reactivate suspended accounts. Reversing a role change requires a new audited action." }
    end
  end

  def reason(form, label)
    div do
      form.label :reason, label
      form.text_area :reason, required: true, maxlength: 2000, class: "moderation-reason"
    end
  end
end
