require "mixing_board/wire_client"

class RizzWireClient < MixingBoard::WireClient
  def self.resource = AthleteAceMcp.resource

  def self.account_for(sub, epoch)
    binding = AceRizzBinding.active.includes(:ace).find_by(rizz_sub: sub)
    binding.ace if binding && epoch >= binding.rizz_session_epoch
  end
end
