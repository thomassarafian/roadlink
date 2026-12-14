module Api
  module V1
    module Admin
      # Lets the team drive the Common API rollout (per market, by percentage)
      # without a deployment.
      class FeatureFlagsController < ApplicationController
        before_action :authenticate!
        before_action :require_admin!

        def index
          render json: { data: FeatureFlag.order(:key).map { |f| serialize(f) } }
        end

        def update
          flag = FeatureFlag.find_by!(key: params[:id])
          if flag.update(params.require(:feature_flag).permit(:enabled, :rollout_percentage, allowed_markets: []))
            Rails.logger.info(event: "feature_flag_updated", key: flag.key, by: current_user.id, changes: flag.saved_changes.except("updated_at"))
            render json: serialize(flag)
          else
            render_error(:validation_failed, status: :unprocessable_entity, details: flag.errors.to_hash)
          end
        end

        private

        def serialize(flag)
          flag.slice(:key, :enabled, :rollout_percentage, :allowed_markets, :description, :updated_at)
        end
      end
    end
  end
end
