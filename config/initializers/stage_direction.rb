if StageDirection::Staging.enabled?
  StageDirection.settings.site_name = "AthleteAce"
  StageDirection.settings.stylesheet = Rails.root.join("config/stage_direction.css").read

  StageDirection::Staging.configure do |request|
    request.env["warden"]&.user(:ace)&.admin?
  end
end
