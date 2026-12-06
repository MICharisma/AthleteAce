require "rails_helper"

RSpec.describe PostshibaConfig do
  let(:mailer) do
    Class.new do
      class << self
        attr_accessor :delivery_method, :postshiba_settings, :file_settings, :perform_deliveries,
          :raise_delivery_errors, :default_url_options, :interceptor

        def register_interceptor(interceptor)
          self.interceptor = interceptor
        end
      end
    end
  end
  let(:variables) { {} }
  let(:environment) { ActiveSupport::EnvironmentInquirer.new("production") }

  def configure
    described_class.new(environment: environment, variables: variables, root: Rails.root).apply(mailer)
  end

  it "uses PostShiba and the production host in production" do
    configure
    expect(mailer.delivery_method).to eq(:postshiba)
    expect(mailer.default_url_options).to eq(host: "athleteace.win", protocol: "https")
    expect(mailer.postshiba_settings).to eq(api_key: nil, cluster_id: nil)
    expect(mailer).to have_attributes(perform_deliveries: true, raise_delivery_errors: true, interceptor: nil)
  end

  it "uses APP_HOST and the configured PostShiba settings" do
    variables.merge!("APP_HOST" => "mail.example.com", "POSTSHIBA_API_KEY" => "key", "POSTSHIBA_CLUSTER_ID" => "cluster")
    configure
    expect(mailer.default_url_options[:host]).to eq("mail.example.com")
    expect(mailer.postshiba_settings).to eq(api_key: "key", cluster_id: "cluster")
  end

  context "on Railway staging running production Rails" do
    before { variables["RAILWAY_ENVIRONMENT_NAME"] = "staging" }

    it "saves mail to files with the staging host without a key" do
      configure
      expect(mailer.delivery_method).to eq(:file)
      expect(mailer.file_settings[:location]).to eq(Rails.root.join("tmp/mails").to_s)
      expect(mailer.default_url_options[:host]).to eq("begin.athleteace.win")
    end

    it "requires a recipient before enabling PostShiba" do
      variables["POSTSHIBA_API_KEY"] = "key"
      expect { configure }.to raise_error(/Set MAILER_TEST_RECIPIENT/)
    end

    it "registers the interceptor and honors APP_HOST with a recipient" do
      variables.merge!("POSTSHIBA_API_KEY" => "key", "MAILER_TEST_RECIPIENT" => "safe@example.com", "APP_HOST" => "stage.example.com")
      configure
      expect(mailer.delivery_method).to eq(:postshiba)
      expect(mailer.default_url_options[:host]).to eq("stage.example.com")
      expect(mailer.interceptor).to eq(described_class::NonProductionMailInterceptor)
    end
  end

  context "in staging" do
    let(:environment) { ActiveSupport::EnvironmentInquirer.new("staging") }

    it "saves mail to files with the staging host without a key" do
      configure
      expect(mailer.delivery_method).to eq(:file)
      expect(mailer.file_settings[:location]).to eq(Rails.root.join("tmp/mails").to_s)
      expect(mailer.default_url_options[:host]).to eq("begin.athleteace.win")
    end

    it "requires a recipient before enabling PostShiba" do
      variables["POSTSHIBA_API_KEY"] = "key"
      expect { configure }.to raise_error(/Set MAILER_TEST_RECIPIENT/)
    end

    it "registers the interceptor and honors APP_HOST with a recipient" do
      variables.merge!("POSTSHIBA_API_KEY" => "key", "MAILER_TEST_RECIPIENT" => "safe@example.com", "APP_HOST" => "stage.example.com")
      configure
      expect(mailer.delivery_method).to eq(:postshiba)
      expect(mailer.default_url_options[:host]).to eq("stage.example.com")
      expect(mailer.interceptor).to eq(described_class::NonProductionMailInterceptor)
    end
  end

  context "in development" do
    let(:environment) { ActiveSupport::EnvironmentInquirer.new("development") }

    it "saves mail to files with the local host without a key" do
      configure
      expect(mailer.delivery_method).to eq(:file)
      expect(mailer.default_url_options[:host]).to eq("athleteace.test")
    end
  end

  it "redirects all recipients outside production" do
    message = Mail.new(to: "original@example.com", cc: "copy@example.com", bcc: "hidden@example.com")
    allow(ENV).to receive(:fetch).with("MAILER_TEST_RECIPIENT").and_return("safe@example.com")
    described_class::NonProductionMailInterceptor.delivering_email(message)
    expect(message.to).to eq([ "safe@example.com" ])
    expect(message.cc).to be_nil
    expect(message.bcc).to be_nil
  end
end
