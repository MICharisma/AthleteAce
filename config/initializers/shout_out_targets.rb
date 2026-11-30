Rails.application.config.to_prepare do
  ShoutOuts::TargetHandler.registry = {
    "Player" => ShoutOutTargetHandlers::PlayerTarget,
    "Team" => ShoutOutTargetHandlers::TeamTarget,
    "Activation" => ShoutOutTargetHandlers::ActivationTarget
  }.freeze
end
