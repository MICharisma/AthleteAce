module ShoutOutStyle
  extend ActiveSupport::Concern

  # A blast renders the message's lettering; a boom animates the card around it.
  # Both draw their color from the target's team palette.
  BLASTS = %w[plain varsity chrome neon jumbotron comic].freeze
  BOOMS = %w[still sheen beam haze].freeze

  included do
    validates :blast, inclusion: { in: BLASTS }
    validates :boom, inclusion: { in: BOOMS }
  end
end
