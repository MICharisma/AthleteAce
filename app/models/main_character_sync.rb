# A Figure's standing with MainCharacter. States:
#   pending       not yet sent
#   synced        placed in a MainCharacter entity, whose code the figure adopted
#   review        held by MainCharacter until someone decides an identity review
#   merge_needed  MainCharacter placed the figure in an entity another Figure holds
#   failed        the last attempt could not reach MainCharacter or conflicted
#   skipped       nothing MainCharacter can import (no athletic profile or no name)
class MainCharacterSync < ApplicationRecord
  STATES = %w[pending synced review merge_needed failed skipped].freeze

  belongs_to :figure

  validates :state, inclusion: { in: STATES }
  validates :figure_id, uniqueness: true
end
