# frozen_string_literal: true

class Admin::AttestationForm < Admin::ClaimForm
  def initialize(kind:, claim:, attestation:, error:)
    @kind = kind
    @claim = claim
    @attestation = attestation
    @error = error
  end

  def view_template
    persisted = @attestation.persisted?
    url = persisted ? admin_claim_attestation_path(@kind, @claim, @attestation) : admin_claim_attestations_path(@kind, @claim)
    editor :attestation, url, method: persisted ? :patch : :post do
      field :entity_code, @attestation.entity_code, label: "Entity code" unless persisted
      source_material
      attribution
      capture_date
      paragraph :context, @attestation.context, hint: "What exactly this supports, and how."
      p(class: "round-caption") { "Saving evidence returns the claim to pending review." }
      actions "Save attestation", cancel: admin_figure_claim_path(@kind, @claim)
    end
  end

  private

  def source_material
    choices :content_form, Attestation::CONTENT_FORMS.map { [ it.humanize, it ] }, @attestation.content_form, label: "Form"
    paragraph :body, @attestation.body, label: "Text", hint: "Required for text: the author's exact wording."
    field :url, @attestation.url, label: "Source URL", hint: "Required for links; the original page for images and videos."
    field :media_url, @attestation.media_url, label: "Media URL", hint: "Image or video URL, when different from the source page."
    paragraph :excerpt, @attestation.excerpt, label: "Excerpt or caption"
    field :locator, @attestation.locator, label: "Locator", hint: "Paragraph, page or timestamp, like 04:12-04:40."
  end

  def attribution
    field :author_code, @attestation.author&.entity_code, label: "Author Figure code", hint: "When the original author or speaker is a Figure. You are recorded separately as the person entering it."
    field :author_name, @attestation.author_name, label: "Author name", hint: "As the source credits them. Leave blank if unknown."
    field :source_title, @attestation.source_title
    field :publisher, @attestation.publisher
    field :published_on, @attestation.published_on, label: "Published", hint: FigureClaimsHelper::PARTIAL_DATE_HINT
  end

  def capture_date
    div do
      @form.label :captured_at, "Captured"
      @form.datetime_local_field :captured_at, value: @attestation.captured_at&.strftime("%Y-%m-%dT%H:%M"), class: "account-input"
    end
  end
end
