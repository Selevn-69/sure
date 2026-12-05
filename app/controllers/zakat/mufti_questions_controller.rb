# A placeholder for asking a mufti about one account. Nothing is saved or sent.
class Zakat::MuftiQuestionsController < ApplicationController
  include ZakatGateable

  def show
    @account = Current.user.owned_accounts.find(params[:account_id])
    @settings = Zakat::Settings.new(Current.user)
    @category = Zakat::Classification.category_for(@account)
  end
end
