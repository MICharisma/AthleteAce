if StageDirection::Staging.enabled?
  StageDirection::Staging.configure do |request|
    request.env["warden"]&.user(:ace)&.admin?
  end
end
