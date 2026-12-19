# frozen_string_literal: true

class Admin::ClaimIdentities < ApplicationComponent
  def initialize(title, kind, records)
    @title = title
    @kind = kind
    @records = records
  end

  def view_template
    render RoundPanel.new("#{@title} (#{@records.size})", id: "identities-#{@kind}") do
      link_to "Add #{@kind}", admin_new_claim_identity_path(@kind), class: "tool-button"
      render AccountHistory.new(@records) do |record|
        plain "#{record.name} · "
        span(class: "round-caption") { record.entity_code }
        p { record.routine } if record.try(:routine).present?
      end
    end
  end
end
