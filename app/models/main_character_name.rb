# The name MainCharacter authorizes AthleteAce to show for one Figure and display
# purpose ("referring" or "short"). MainCharacterNames keeps these rows in step with
# MainCharacter; rendering reads them and never calls MainCharacter.
#
# A current row with no display_name means MainCharacter has no name AthleteAce may
# show, so the page shows a neutral label. An invalidated row is waiting for
# a refetch and shows the neutral label too.
class MainCharacterName < ApplicationRecord
  PURPOSES = %w[referring short].freeze

  belongs_to :figure

  validates :purpose, inclusion: { in: PURPOSES }
  validates :state, inclusion: { in: %w[current invalidated] }

  def label
    display_name if state == "current"
  end
end
