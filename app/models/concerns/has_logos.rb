module HasLogos
  extend ActiveSupport::Concern

  FILES = { asset_representations: { file_attachment: :blob } }.freeze
  DISPLAY_LOGOS = { primary_logo: FILES, current_logos: FILES }.freeze

  included do
    has_many :logos, as: :owner, dependent: :destroy
    has_many :current_logos, -> { where(ongoing: true).order(:entity_code) }, as: :owner, class_name: "Logo"
    belongs_to :primary_logo, class_name: "Logo", optional: true
    validate :primary_logo_matches_owner
  end

  def display_logo_image
    primary_logo&.image || current_logos.select(&:image)
      .min_by { |logo| [ logo.image.content_type == "image/svg+xml" ? 1 : 0, logo.role == "primary" ? 0 : 1 ] }&.image
  end

  private

  def primary_logo_matches_owner
    errors.add :primary_logo, "must belong to this #{model_name.human.downcase}" if primary_logo && primary_logo.owner != self
  end
end
