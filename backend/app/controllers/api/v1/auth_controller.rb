module Api
  module V1
    class AuthController < ApplicationController
      before_action :authenticate!, only: :logout

      # Rack::Attack limits each IP; this one protects a single account against an
      # attack spread over many IPs.
      rate_limit to: 10, within: 5.minutes, only: :login, name: "login_account",
                 by: -> { Digest::SHA256.hexdigest(normalized_email) }, with: :render_rate_limited

      def signup
        user = User.new(params.expect(user: %i[email password full_name locale]))
        if user.save
          render json: session_payload(user), status: :created
        else
          render_error(:validation_failed, status: :unprocessable_entity, details: user.errors.to_hash)
        end
      end

      def login
        # authenticate_by hashes the password even for unknown emails, so response
        # times do not reveal which accounts exist.
        if (user = User.authenticate_by(email: normalized_email, password: params.expect(:password).to_s))
          render json: session_payload(user)
        else
          render_error(:invalid_credentials, status: :unauthorized)
        end
      end

      # Tokens are stateless: bumping the version revokes every token of the user,
      # on all devices.
      def logout
        current_user.increment!(:token_version)
        head :no_content
      end

      private

      def normalized_email = params.expect(:email).to_s.strip.downcase

      def session_payload(user)
        { token: AuthToken.issue(user), user: UserSerializer.new(user).as_json }
      end
    end
  end
end
