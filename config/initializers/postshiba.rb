# frozen_string_literal: true

unless Rails.env.test?
  Rails.application.config.after_initialize do
    PostshibaConfig.new.apply(ActionMailer::Base)
  end
end
