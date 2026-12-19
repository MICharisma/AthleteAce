# frozen_string_literal: true

class Accounts::Access < Accounts::Page
  include Phlex::Rails::Helpers::FormFor

  register_output_helper :google_sign_in_button
  register_output_helper :rizz_sign_in_button
  register_value_helper :account_password_hint
  register_value_helper :devise_mapping
  register_value_helper :resource
  register_value_helper :resource_name

  def help_links
    render partial("aces/shared/links")
  end

  def providers
    google_sign_in_button
    rizz_sign_in_button
  end

  def sign_in(url, reset_url)
    form_for resource, as: resource_name, url: url, html: { class: "account-form" } do |form|
      email_field form, autofocus: true
      field form, :password, type: :password, autocomplete: "current-password", required: true
      div(class: "account-options") do
        if devise_mapping.rememberable?
          label(class: "account-remember") do
            form.check_box :remember_me
            span { "Remember me" }
          end
        end
        link_to "Forgot your password?", reset_url if devise_mapping.recoverable?
      end
      form.submit "Sign in", class: "game-button"
    end
  end

  def email_instructions(url, submit, **options)
    account_form url do |form|
      email_field form, autofocus: true, **options
      form.submit submit, class: "game-button"
    end
  end

  def reset_password(url)
    account_form url, method: :put do |form|
      form.hidden_field :reset_password_token
      new_password_fields form, label: "New password", confirmation: "Confirm new password", autofocus: true, hint: account_password_hint
      form.submit "Change my password", class: "game-button"
    end
  end

  private

  def account_form(url, method: :post)
    form_for resource, as: resource_name, url: url, html: { method: method, class: "account-form" } do |form|
      errors_for resource
      yield form
    end
  end
end
