require "mixing_board/wire_controller"

module Mcp
  class StatementsController < MixingBoard::WireController
    self.wire_app = AthleteAceMcp
    self.realm = "AthleteAce"
    self.resource_name = "AthleteAce statement intake"
  end
end
