class SessionCleanupJob < ApplicationJob
  queue_as :default

  def perform
    Session.cleanup_expired
    Rails.logger.info "Cleaned up expired sessions at #{Time.current}"
  end
end