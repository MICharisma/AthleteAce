# frozen_string_literal: true

class FigureConnections::Evidence < ApplicationComponent
  include Phlex::Rails::Helpers::DOMID
  include Phlex::Rails::Helpers::ImageTag

  def initialize(attestations)
    @attestations = attestations
  end

  def view_template
    return if @attestations.empty?

    details(class: "connection-evidence") do
      summary { pluralize @attestations.size, "source" }
      ul do
        @attestations.each do |record|
          li(id: dom_id(record, :public_card_for)) { citation record }
        end
      end
    end
  end

  private

  def citation(record)
    byline record
    blockquote { record.body } if record.body
    excerpt record
    p(class: "round-caption") { "#{record.video? ? "Segment" : "Location"}: #{record.locator}" } if record.locator
    p { record.context } if record.context
    [ record.url, record.media_url ].compact.uniq.each { |url| source_link url, video: record.video? }
  end

  def byline(record)
    p(class: "round-caption") do
      plain "#{record.content_form.humanize} · By "
      if record.author
        link_to record.author.display_name, figure_path(record.author), class: "connection-link"
      else
        plain record.author_name.presence || "Author unknown"
      end
      publication = [ record.source_title, record.publisher ].compact_blank.join(", ")
      plain " · #{publication}" if publication.present?
      plain record.published_on ? " · Published #{record.published_on}" : " · Publication date unknown"
    end
  end

  def excerpt(record)
    if record.image? && record.media_url
      figure do
        image_tag record.media_url, alt: record.excerpt.presence || "Image supporting this connection", loading: "lazy", class: "connection-media"
        figcaption { record.excerpt } if record.excerpt
      end
    elsif record.excerpt
      blockquote { record.excerpt }
    end
  end

  def source_link(url, video:)
    link_to url, rel: "noopener noreferrer nofollow", target: "_blank", class: "tool-link" do
      plain video ? "Watch the source" : "Open the source"
      icon "arrow-up-right", size: 14
      span(class: "sr-only") { " (opens #{url} in a new tab)" }
    end
  end
end
