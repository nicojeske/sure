# Builds one card's proposal from its receipt or hint (MonthlyReview#read_receipt_later
# or Transaction::AnnotationSuggester#request_suggestion claimed it) and
# refreshes the card. On annotate_transaction's AI queue: someone is looking
# at that card.
class MonthlyReview::ReadReceiptJob < ApplicationJob
  queue_as { Ai::Routes.queue_for(:annotate_transaction) }

  def perform(suggestion, user)
    return unless suggestion.pending? && user.family_id == suggestion.family_id

    entry = suggestion.entry
    Transaction::AnnotationSuggester.new(suggestion.family, user: user).build(suggestion)
    Turbo::StreamsChannel.broadcast_refresh_to(suggestion.family, :monthly_review, entry)
  end
end
