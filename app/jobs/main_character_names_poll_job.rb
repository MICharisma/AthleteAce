class MainCharacterNamesPollJob < ApplicationJob
  def perform
    MainCharacterNames.new.poll if MainCharacterNames.enabled?
  end
end
