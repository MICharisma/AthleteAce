# frozen_string_literal: true

class Accounts::Registration < Accounts::Access
  def google_account(connected)
    if connected
      p(class: "account-hint") { "Your Google email is verified. Choose your handle and display name to finish signing up." }
      link_to "Use another account", cancel_ace_registration_path, class: "account-hint"
    else
      google_sign_in_button
    end
  end

  def sign_up(url, google:)
    account_form url do |form|
      handle_field form
      display_name_field form
      email_field form, readonly: google
      new_password_fields form, hint: account_password_hint unless google
      form.submit "Sign up", class: "game-button"
    end
  end

  def settings(url)
    account_form url, method: :put do |form|
      email_field form, autofocus: true
      if devise_mapping.confirmable? && resource.pending_reconfirmation?
        p(class: "account-hint", role: "status") { "Currently waiting confirmation for: #{resource.unconfirmed_email}" }
      end
      new_password_fields form, label: "New password", confirmation: "Confirm new password", required: false,
        hint: [ "Leave blank to keep your current password.", account_password_hint ].compact.join(" ")
      field form, :current_password, type: :password, label: "Current password", autocomplete: "current-password",
        required: true, hint: "Required to save changes to your email or password."
      form.submit "Save account settings", class: "game-button"
    end
  end

  def close_account(url)
    section(class: "account-danger", aria: { labelledby: "account-danger-title" }) do
      h2(id: "account-danger-title", class: "account-danger-title") { "Close account" }
      p(class: "account-description") { "Permanently close your Athlete Ace account. Accounts with financial records cannot be closed here." }
      button_to "Cancel my account", url, method: :delete, class: "account-danger-button",
        data: { turbo_confirm: "Are you sure you want to permanently close your account?" }
    end
  end

  def profile_links
    nav(class: "account-links", aria: { label: "Account navigation" }) do
      link_to "View profile", profile_path
      link_to "Edit profile", edit_profile_path
    end
  end
end
