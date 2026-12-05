class Zakat::ClassificationsController < ApplicationController
  include ZakatGateable

  before_action :set_classification

  def edit
  end

  def update
    @classification.assign_attributes(classification_params)
    # The form always sends these, whatever the category.
    @classification.assign_attributes(grams: nil, karat: nil) unless @classification.metal

    if @classification.save
      redirect_to zakat_path, notice: t(".success")
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @classification.destroy!
    redirect_to zakat_path, notice: t(".success")
  end

  private
    # Zakat is owed by the owner, so sharing an account, even with full control,
    # doesn't let anyone else classify it.
    def set_classification
      @account = Current.user.owned_accounts.find(params[:account_id])
      @classification = @account.zakat_classification || @account.build_zakat_classification
      @classification.classified_by = Current.user
    end

    def classification_params
      params.require(:zakat_classification).permit(:category, :grams, :purity)
    end
end
