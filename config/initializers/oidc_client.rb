# To avoid having Rails.env.development? tests in code to choose whether a real
# or fake client should be used, we draw it out into the initializers and set
# here from an env var. We don't want this set if we're in production, though,
# even if the env var is set.

Rails.application.config.to_prepare do
  Rails.application.config.oidc_client_class =
    (ENV["FAKE_OIDC_CLIENT"] == "true") && !Rails.env.production? ? OidcClient::Fake : OidcClient
end
