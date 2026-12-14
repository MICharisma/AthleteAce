class MainCharacterNamesRevalidateJob < ApplicationJob
  def perform
    MainCharacterNames.new.revalidate if MainCharacterNames.enabled?
  end
end
