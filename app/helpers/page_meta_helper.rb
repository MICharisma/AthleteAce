# Page titles and the tags search engines and link previews read. Every page is titled "Page · Athlete Ace";
# a page that names nothing falls back to the site's own title and description. Production's canonical links
# all name athleteace.win, whichever host served the page; staging and development keep their own host, so link
# previews there open the record that exists there, and ask search engines to stay away.
module PageMetaHelper
  PRODUCTION_URL = "https://athleteace.win"

  def page_meta_tags
    display_meta_tags site: site_name, separator: "·", reverse: true, description: t("public_pages.home.description"),
      canonical: canonical_page_url, noindex: noindex_site?,
      og: { site_name:, type: "website", title: :title, description: :description, url: :canonical },
      twitter: { card: "summary" }
  end

  # The title and description a shared partial shows, unless the page already set its own.
  def page_meta_defaults(title:, description: nil)
    set_meta_tags({ title:, description: }.compact.reject { |key, _| meta_tags[key].present? })
  end

  def canonical_page_url
    (noindex_site? ? request.base_url : PRODUCTION_URL) + request.path
  end

  def noindex_site?
    !Rails.env.production? || ENV["RAILWAY_ENVIRONMENT_NAME"] == "staging"
  end

  private

  def site_name
    t "public_pages.home.brand"
  end
end
