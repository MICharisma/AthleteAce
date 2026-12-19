# frozen_string_literal: true

class Admin::ClaimForm < ApplicationComponent
  include Phlex::Rails::Helpers::FormWith

  register_value_helper :options_for_select

  private

  def editor(scope, url, method: :post, reload: nil)
    if @error
      div(role: "alert", class: "round-panel") do
        p { @error }
        link_to "Reload current claim", reload, class: "tool-link" if reload
      end
    end
    section(class: "round-panel") do
      form_with scope: scope, url: url, method: method, class: "people-actions catalog-form" do |form|
        @form = form
        yield
      end
    end
  end

  def field(key, value, label: key.to_s.humanize, hint: nil, **options)
    control key, label, hint do
      @form.text_field key, value: value, class: "account-input", **options
    end
  end

  def paragraph(key, value, label: key.to_s.humanize, hint: nil)
    control key, label, hint do
      @form.text_area key, value: value, rows: 3, class: "moderation-reason"
    end
  end

  def choices(key, options, value, label:, blank: nil)
    control key, label do
      @form.select key, options_for_select(options, value), { include_blank: blank }, class: "account-input"
    end
  end

  def control(key, label, hint = nil)
    div do
      @form.label key, label
      yield
      p(class: "round-caption") { hint } if hint
    end
  end

  def actions(submit, cancel: nil)
    div(class: "page-actions") do
      @form.submit submit, class: "tool-button"
      link_to "Cancel", cancel, class: "tool-link" if cancel
    end
  end
end
