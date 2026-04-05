class NotificationsController < ApplicationController
  def index
    @notifications = current_member.notifications.latest
  end

  def update
    notification = current_member.notifications.find(params[:id])
    notification.mark_read!
    redirect_back fallback_location: notifications_path, notice: "Notification marked as read."
  end

  def mark_all_read
    current_member.notifications.unread.find_each(&:mark_read!)
    redirect_to notifications_path, notice: "Notifications marked as read."
  end
end
