module PageMetaHelper
  PRODUCTION_URL = "https://athleteace.win"

  def page_meta_tags
    display_meta_tags **page_title_options, description: t("public_pages.home.description"),
      canonical: canonical_page_url, noindex: noindex_site?,
      og: { site_name: site_name, type: "website", title: :title, description: :description, url: :canonical },
      twitter: { card: "summary" }
  end

  # A promoted results frame updates the browser title without rendering the layout.
  def results_page_title
    display_title page_title_options
  end

  def canonical_page_url
    (noindex_site? ? request.base_url : PRODUCTION_URL) + request.path
  end

  private

  def page_title_options
    { title: content_for(:title), site: site_name, separator: "·", reverse: true }
  end

  def site_name
    t "public_pages.home.brand"
  end

  def noindex_site?
    !Rails.env.production? || ENV["RAILWAY_ENVIRONMENT_NAME"] == "staging"
  end
end
