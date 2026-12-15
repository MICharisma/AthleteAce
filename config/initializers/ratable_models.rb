Rails.application.config.ratable_models = [
  'Player',
  'Team',
  'Division'
]

Rails.application.config.ratable_models_hash = Rails.application.config.ratable_models.index_by(&:itself)
