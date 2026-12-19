# frozen_string_literal: true

class Admin::ClaimEvidence < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  register_value_helper :l

  def initialize(claim:, kind:)
    @claim = claim
    @kind = kind
  end

  def view_template
    render RoundPanel.new("Evidence", id: "claim-evidence-title") do
      p { "No attestations yet." } if @claim.attestations.empty?
      ul(class: "wallet-history claim-evidence") do
        @claim.attestations.includes(:author, :entered_by).each do |attestation|
          li(id: dom_id(attestation, :preview_for)) do
            preview attestation
            citation attestation
            p { attestation.context.presence || "No explanation of what this supports." }
            controls attestation
          end
        end
      end
    end
  end

  private

  def preview(attestation)
    p do
      strong { attestation.content_form.humanize }
      plain " · #{attestation.entity_code}"
      plain " · incomplete" unless attestation.complete?
    end
    blockquote { attestation.body } if attestation.body
    [ attestation.url, attestation.media_url ].compact.uniq.each do |url|
      p { link_to url, url, rel: "noopener noreferrer nofollow", target: "_blank" }
    end
    if attestation.excerpt
      p { [ "“#{attestation.excerpt}”", attestation.locator ].compact.join(" · ") }
    elsif attestation.locator
      p { attestation.locator }
    end
  end

  def citation(attestation)
    source = [ attestation.source_title, attestation.publisher ].compact.join(", ").presence || "source untitled"
    author = attestation.author&.name || attestation.author_name || "unknown author"
    captured = attestation.captured_at ? l(attestation.captured_at, format: :long) : "unknown"
    p(class: "round-caption") do
      plain "By #{author} · #{source} · published #{attestation.published_on || 'date unknown'}"
      plain " · captured #{captured} · entered by #{attestation.entered_by&.public_name || 'import or maintenance'}"
    end
  end

  def controls(attestation)
    div(class: "page-actions") do
      link_to "Edit", admin_edit_claim_attestation_path(@kind, @claim, attestation), class: "tool-link"
      button_to "Remove", admin_claim_attestation_path(@kind, @claim, attestation), method: :delete, class: "tool-link", form: { data: { turbo_confirm: "Remove this attestation? The claim returns to pending review." } }
    end
  end
end
