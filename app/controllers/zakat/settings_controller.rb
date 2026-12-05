class Zakat::SettingsController < ApplicationController
  include ZakatGateable

  before_action :set_settings

  def edit
  end

  def update
    @settings.assign_attributes(settings_params)

    if @settings.save
      redirect_to zakat_path, notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_settings
      @settings = Zakat::Settings.new(Current.user)
    end

    def settings_params
      params.require(:zakat_settings).permit(:madhhab, :nisab_metal, :zakat_date, :calendar, :gold_price, :silver_price)
    end
end
