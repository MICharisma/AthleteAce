# frozen_string_literal: true

class Accounts::Page < ApplicationComponent
  register_output_helper :ace_identity

  def initialize(title, description)
    @title = title
    @description = description
  end

  def view_template
    view_context.set_meta_tags title: @title, description: @description, noindex: true
    section(class: "account-card", aria: { labelledby: "account-title" }) do
      header(class: "account-heading") do
        span(class: "account-mark") { icon "bolt", size: 24 }
        p(class: "eyebrow") { "Athlete Ace" }
        h1(id: "account-title", class: "page-title") { @title }
        p(class: "account-description") { @description }
      end
      yield
    end
  end

  private

  def errors_for(record)
    render partial("aces/shared/error_messages", resource: record) if record.errors.any?
  end

  def field(form, attribute, type:, label: nil, hint: nil, **options)
    hint_id = "#{form.object_name}_#{attribute}_hint"
    options[:aria] = { describedby: hint_id } if hint
    div(class: "account-field") do
      form.label attribute, label
      form.public_send("#{type}_field", attribute, class: "account-input", **options)
      p(id: hint_id, class: "account-hint") { hint } if hint
    end
  end

  def handle_field(form, autofocus: true, label: "Handle", hint: "3–24 letters, numbers, or underscores. Your handle stays fixed.")
    field form, :username, type: :text, label: label, hint: hint, autofocus: autofocus, autocomplete: "username",
      required: true, minlength: 3, maxlength: 24, pattern: "[A-Za-z0-9_]{3,24}"
  end

  def display_name_field(form, label: "Display name")
    field form, :display_name, type: :text, label: label, autocomplete: "nickname", required: true, maxlength: 60
  end

  def email_field(form, **options)
    field form, :email, type: :email, autocomplete: "email", required: true, **options
  end

  def new_password_fields(form, hint:, label: nil, confirmation: "Confirm password", required: true, autofocus: false)
    field form, :password, type: :password, label: label, hint: hint, autocomplete: "new-password", required: required, autofocus: autofocus
    field form, :password_confirmation, type: :password, label: confirmation, autocomplete: "new-password", required: required
  end
end
