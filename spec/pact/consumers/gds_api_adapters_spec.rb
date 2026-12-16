ENV["PACT_DO_NOT_TRACK"] = "true"

require "pact/rspec"

require "gds_api/test_helpers/email_alert_api"
require "rspec/mocks"
require "webmock"

Pact::Provider::ProviderStateConfiguration.include(
  GdsApi::TestHelpers::EmailAlertApi,
  GovukAccountSessionHelper,
  RSpec::Mocks::ExampleMethods,
  WebMock::API,
)

# rubocop:disable RSpec/EmptyExampleGroup
RSpec.describe "Verify pacts from GDS API Adapter", :pact do
  http_pact_provider "Account API", opts: {
    http_port: 9292,
    pact_uri: ENV["PACT_URI"],
    broker_url: ENV.fetch("PACT_BROKER_BASE_URL", "https://govuk-pact-broker-6991351eca05.herokuapp.com"),
    consumer_name: "GDS API Adapters",
    consumer_version_selectors: [
      { branch: ENV.fetch("PACT_CONSUMER_VERSION", "branch-main").delete_prefix("branch-") },
    ],
    log_level: :warn,
    logger: Rails.logger,
    fail_if_no_pacts_found: true,
  }

  before_state_setup do
    Rails.application.config.oidc_client_class = OidcClient::Fake
  end

  after_state_teardown do
    OidcUser.delete_all
  end

  provider_state "there is a valid OAuth response" do
    set_up do
      FactoryBot.create(:oidc_user, sub: "user-id", email: "user@example.com", email_verified: true)
      auth_request = AuthRequest.generate!
      allow(AuthRequest).to receive(:from_oauth_state).and_return(auth_request)
    end

    tear_down do
      allow(AuthRequest).to receive(:from_oauth_state).and_return(nil)
    end
  end

  provider_state "there is a valid OAuth response, with the redirect path '/some-arbitrary-path'" do
    set_up do
      FactoryBot.create(:oidc_user, sub: "user-id", email: "user@example.com", email_verified: true)
      auth_request = AuthRequest.generate!(redirect_path: "/some-arbitrary-path")
      allow(AuthRequest).to receive(:from_oauth_state).and_return(auth_request)
    end

    tear_down do
      allow(AuthRequest).to receive(:from_oauth_state).and_return(nil)
    end
  end

  provider_state "there is a valid OAuth response, with cookie consent 'true'" do
    set_up do
      FactoryBot.create(:oidc_user, sub: "user-id", email: "user@example.com", email_verified: true, cookie_consent: true)
      auth_request = AuthRequest.generate!(redirect_path: "/some-arbitrary-path")
      allow(AuthRequest).to receive(:from_oauth_state).and_return(auth_request)
    end

    tear_down do
      allow(AuthRequest).to receive(:from_oauth_state).and_return(nil)
    end
  end

  provider_state "there is a valid user session" do
    set_up do
      FactoryBot.create(:oidc_user, sub: "user-id", email: "user@example.com", email_verified: true)
      account_session = placeholder_govuk_account_session_object(user_id: "user-id", mfa: true)
      allow(AccountSession).to receive(:deserialise).and_return(account_session)
    end
  end

  provider_state "there is a valid user session, with an attribute called 'email'" do
    set_up do
      FactoryBot.create(:oidc_user, sub: "user-id", email: "email@example.com", email_verified: true)
      account_session = placeholder_govuk_account_session_object(user_id: "user-id", mfa: true)
      allow(AccountSession).to receive(:deserialise).and_return(account_session)
    end
  end

  provider_state "there is a user with subject identifier 'the-subject-identifier'" do
    set_up do
      user = FactoryBot.create(:oidc_user, sub: "the-subject-identifier")
      stub_request(:get, "#{GdsApi::TestHelpers::EmailAlertApi::EMAIL_ALERT_API_ENDPOINT}/subscribers/govuk-account/#{user.id}").to_return(status: 404)
    end
  end

  provider_state "there is a user with email address 'email@example.com'" do
    set_up do
      FactoryBot.create(:oidc_user, email: "email@example.com")
    end
  end
end
# rubocop:enable RSpec/EmptyExampleGroup
