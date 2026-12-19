class PublicPage < ApplicationComponent
  register_value_helper :content_for
  register_output_helper :mail_to

  def initialize(page)
    @page = page
  end

  def view_template
    content_for :title, t("public_pages.#{@page}.title")
    content_for :description, t("public_pages.#{@page}.description")
    div(class: "ace-public-page") { yield self }
  end

  def welcome(&)
    introduction t("public_pages.home.heading"), t("public_pages.home.intro"), eyebrow: t("public_pages.home.brand"), &
  end

  def practice
    panel t("public_pages.home.practice_heading"), t("public_pages.home.practice")
  end

  def fan_feed
    panel t("public_pages.home.feed_heading"), t("public_pages.home.feed") do
      link_to t("public_pages.home.read_feed"), feed_path, class: "tool-link"
    end
  end

  def preview_and_browse
    div(class: "ace-public-links") do
      link_to t("public_pages.home.preview"), play_preview_path, class: "tool-button"
      link_to t("public_pages.home.browse"), browse_path, class: "tool-link"
    end
  end

  def questions
    h1(class: "page-title") { t("public_pages.faq.heading") }
    div(class: "play-panel") do
      t("public_pages.faq.questions").each_value do |item|
        section do
          h2 { item.fetch(:question) }
          p { item.fetch(:answer) }
        end
      end
      yield
    end
  end

  def contact_information
    introduction t("public_pages.contact.heading"), t("public_pages.contact.description") do
      contact_email
    end
  end

  def content_requests
    requests = t("public_pages.contact.requests")
    panel requests.fetch(:heading), requests.fetch(:removal), requests.fetch(:opt_out), requests.fetch(:details),
      id: "content-requests", heading_id: "content-requests-heading" do
      contact_email requests.fetch(:email), subject: requests.fetch(:subject)
    end
  end

  def affiliations
    panel t("public_pages.contact.independence_heading"), t("public_pages.independence"), t("public_pages.fan_credit"),
      heading_id: "independence-heading"
  end

  def footer_links(&)
    footer(class: "ace-public-links", &)
  end

  def faq_link
    link_to t("public_pages.faq.heading"), faq_path, class: "tool-link"
  end

  def contact_link
    link_to t("public_pages.contact.link"), contact_path, class: "tool-link"
  end

  private

  def introduction(heading, text, eyebrow: nil)
    header(class: "play-panel") do
      p(class: "eyebrow") { eyebrow } if eyebrow
      h1(class: "page-title") { heading }
      p { text }
      yield if block_given?
    end
  end

  def panel(title, *paragraphs, id: nil, heading_id: nil)
    section(id: id, class: "play-panel", aria: { labelledby: heading_id }) do
      h2(id: heading_id) { title }
      paragraphs.each { |text| p { text } }
      yield if block_given?
    end
  end

  def contact_email(label = nil, subject: "Athlete Ace")
    p { mail_to "mike@micharisma.com", label, subject: subject, class: "tool-link" }
  end
end
