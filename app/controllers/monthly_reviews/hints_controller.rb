# A typed hint ("Apfelentkerner + Handwärmer") for the card's transaction:
# the AI builds a proposal from it (plus the card's receipt, if any) in the
# background, and the card shows it once it is ready.
class MonthlyReviews::HintsController < ApplicationController
  include MonthlyReviewScoped
  include AiFeatureGuard

  before_action :set_entry
  requires_ai :annotate_transaction

  def create
    text = params[:hint].to_s.strip
    return redirect_to(review_card_path(@entry)) if text.blank?

    suggestion = request_suggestion(hint: text)

    redirect_to review_card_path(@entry, suggestion_id: suggestion.id)
  end
end
