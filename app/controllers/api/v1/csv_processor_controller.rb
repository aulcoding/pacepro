# app/controllers/api/v1/csv_processor_controller.rb
require 'csv'


module Api
  module V1
    class CsvProcessorController < ApplicationController
      skip_before_action :verify_authenticity_token
      before_action      :authenticate_api_key!

      # POST /api/v1/events/:event_id/process_csv
      def create
        event    = Event.find(params[:event_id])
        csv_data = request.raw_post.presence || params[:file]&.read

        # Validate the CSV structure; will raise InvalidCSVError if malformed
        CsvProcessor.validate_structure!(csv_data)

        # Enqueue the heavy lifting to a background job
        CsvProcessingJob.perform_later(event.id, csv_data)

        head :accepted
      rescue ActiveRecord::RecordNotFound
        render json: { error: 'Event not found' }, status: :not_found
      rescue CsvProcessor::InvalidCSVError => e
        # Log validation errors so admins can debug bad uploads
        ErrorLog.create!(
          user:    @current_api_key.user,
          event:   event,
          message: e.message,
          details: { context: 'CSV validation' }
        )
        render json: { error: e.message }, status: :unprocessable_entity
      rescue StandardError => e
        # Catch-all for unexpected issues
        ErrorLog.create!(
          user:    @current_api_key&.user,
          event:   (defined?(event) && event),
          message: "Unexpected error: #{e.message}",
          details: { backtrace: e.backtrace.first(5) }
        )
        render json: { error: 'Unexpected server error' }, status: :internal_server_error
      end

      private

      # Simple token-based auth scoped to admin users
      def authenticate_api_key!
        authenticate_or_request_with_http_token do |token, _opts|
          api_key = ApiKey.find_by(token: token, revoked: false)
          @current_api_key = api_key if api_key&.user&.admin?
        end
      end
    end
  end
end
