require "webmock/rspec"

WebMock.disable_net_connect!(allow_localhost: true)

RSpec.configure do |config|
  config.include FactoryBot::Syntax::Methods
  config.include ActiveJob::TestHelper

  config.before do
    Rails.cache.clear
    RedisPool.with(&:flushdb) # test Redis database (db 15)
  end
end

module AuthHelpers
  def auth_headers(user)
    { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
  end

  def json = JSON.parse(response.body)
end

RSpec.configure { |c| c.include AuthHelpers }
