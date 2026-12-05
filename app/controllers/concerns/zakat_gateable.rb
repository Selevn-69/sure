# Zakat is opt-in per user. Controllers for the zakat page and its forms
# include this so a user who hasn't turned it on can't reach them by URL.
module ZakatGateable
  extend ActiveSupport::Concern

  included do
    before_action :require_zakat_enabled!
  end

  private
    def require_zakat_enabled!
      return if Current.user.zakat_enabled?

      redirect_to settings_preferences_path, alert: t("zakat.not_enabled")
    end
end
