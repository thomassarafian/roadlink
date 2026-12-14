module Api
  module V1
    class AuthController < ApplicationController
      def signup
        user = User.new(params.require(:user).permit(:email, :password, :full_name, :locale))
        if user.save
          render json: session_payload(user), status: :created
        else
          render_error(:validation_failed, status: :unprocessable_entity, details: user.errors.to_hash)
        end
      end

      def login
        user = User.find_by(email: params.require(:email).to_s.strip.downcase)
        if user&.authenticate(params.require(:password))
          render json: session_payload(user)
        else
          render_error(:invalid_credentials, status: :unauthorized)
        end
      end

      private

      def session_payload(user)
        { token: AuthToken.issue(user), user: UserSerializer.new(user).as_json }
      end
    end
  end
end
