class PostshibaConfig
  class NonProductionMailInterceptor
    def self.delivering_email(message)
      message.to = ENV.fetch "MAILER_TEST_RECIPIENT"
      message.cc = nil
      message.bcc = nil
    end
  end

  def initialize(environment: Rails.env, variables: ENV, root: Rails.root)
    @environment = environment
    @variables = variables
    @root = root
  end

  def apply(mailer)
    if non_production? && postshiba? && @variables["MAILER_TEST_RECIPIENT"].blank?
      raise "Set MAILER_TEST_RECIPIENT before enabling PostShiba outside production"
    end

    mailer.delivery_method = postshiba? ? :postshiba : :file
    mailer.postshiba_settings = { api_key: @variables["POSTSHIBA_API_KEY"], cluster_id: @variables["POSTSHIBA_CLUSTER_ID"].presence }
    mailer.file_settings = { location: @root.join("tmp/mails").to_s }
    mailer.perform_deliveries = true
    mailer.raise_delivery_errors = true
    mailer.default_url_options = { host: @variables["APP_HOST"].presence || default_host, protocol: "https" }
    mailer.register_interceptor NonProductionMailInterceptor if non_production? && postshiba?
  end

  private

  def non_production?
    !@environment.production? || @variables["RAILWAY_ENVIRONMENT_NAME"] == "staging"
  end

  def postshiba?
    !non_production? || @variables["POSTSHIBA_API_KEY"].present?
  end

  def default_host
    return "athleteace.test" if @environment.development?
    return "begin.athleteace.win" if non_production?

    "athleteace.win"
  end
end
