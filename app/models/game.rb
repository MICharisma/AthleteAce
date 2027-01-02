class Game < Contest
  before_validation { self.kind ||= "game" }
  validates :kind, inclusion: { in: [ "game" ] }

  def neutral_site?
    details&.dig("neutral_site") == true
  end
end
