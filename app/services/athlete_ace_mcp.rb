require "mixing_board/wire_resource"

module AthleteAceMcp
  extend MixingBoard::WireResource

  ENV_PREFIX = "ATHLETEACE"
  DEV_HOST = "build.athleteace.win"
  TEST_HOST = "athleteace.test"
  READ = MixingBoard::Privileges::STATEMENT_SCOPES.fetch(:read)
  WRITE = MixingBoard::Privileges::STATEMENT_SCOPES.fetch(:write)
end
