output_buffer << Phlex::HTML.render_in(self) do |html|
  if attestations.any?
    html.details(class: "connection-evidence") do
      html.summary { pluralize attestations.size, "source" }
      html.ul do
        attestations.each do |attestation|
          html.li(id: (dom_id(attestation, :public_card_for)).to_s) do
            html.p(class: "round-caption") do
              concat attestation.content_form.humanize
              html.plain " · By "
              concat attestation_author(attestation)
              concat " · #{attestation_source(attestation)}" if attestation_source(attestation)
              html.plain " · "
              concat attestation.published_on ? "Published #{attestation.published_on}" : "Publication date unknown"
            end
            if attestation.body
              html.blockquote { attestation.body }
            end
            if attestation.image? && attestation.media_url
              html.figure do
                concat image_tag attestation.media_url, alt: attestation.excerpt.presence || "Image supporting this connection", loading: "lazy", class: "connection-media"
                if attestation.excerpt
                  html.figcaption { attestation.excerpt }
                end
              end
            elsif attestation.excerpt
              html.blockquote { attestation.excerpt }
            end
            if attestation.locator
              html.p(class: "round-caption") do
                concat attestation.video? ? "Segment" : "Location"
                html.plain ": "
                concat attestation.locator
              end
            end
            if attestation.context
              html.p { attestation.context }
            end
            [ attestation.url, attestation.media_url ].compact.uniq.each do |url|
              concat(link_to url, rel: "noopener noreferrer nofollow", target: "_blank", class: "tool-link" do
                concat attestation.video? ? "Watch the source" : "Open the source"
                concat icon "arrow-up-right", size: 14
                html.span(class: "sr-only") do
                  html.plain " (opens "
                  concat url
                  html.plain " in a new tab)"
                end
              end)
            end
          end
        end
      end
    end
  end
end
