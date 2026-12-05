class ZakatsController < ApplicationController
  include ZakatGateable

  def show
    settings = Zakat::Settings.new(Current.user)
    @calculator = Zakat::Calculator.new(Current.user, settings: settings) if settings.valid?
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t(".title"), nil ] ]
  end
end
