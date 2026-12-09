# Shared setup for the monthly review card tests: an October 2026 review for
# the family admin with preview features on, transactions in it, and a
# stubbed AI (stub_ai) that never reaches the network.
module MonthlyReviewTestHelper
  include EntriesTestHelper

  REVIEW_DATE = Date.new(2026, 10, 15)

  def setup_monthly_review
    @user = users(:family_admin)
    @user.update!(preferences: (@user.preferences || {}).merge("preview_features_enabled" => true))
    @family = @user.family
    @account = accounts(:depository)
    @family.accounts.each { |account| account.entries.delete_all }
    @connection = paperless_connections(:one)
    @review = MonthlyReview.for(@family, REVIEW_DATE)
    use_ai_routes
  end

  def review_transaction(name, day: 5, amount: 20, **attributes)
    create_transaction(account: @account, date: Date.new(2026, 10, day), name: name, amount: amount, **attributes)
  end

  def link_receipt(entry, document_id:, status: "linked", score: 0.9, title: "Receipt #{document_id}", mime_type: "application/pdf")
    entry.transaction.receipt_links.create!(
      paperless_connection: @connection, document_id: document_id, status: status, score: score, document_title: title,
      document_mime_type: mime_type
    )
  end

  # Answers annotate_transaction requests with this proposal, `times` times at
  # most. Returns the requests sent.
  def stub_llm(name: "Coffee beans", category: nil, notes: nil, times: 1)
    answer = {
      name: name, merchant_name: nil, category_name: category&.name, tag_names: [], notes: notes,
      receipt_total: nil, split: nil, confidence: 0.9, rationale: "From the receipt", rule_proposal: nil
    }
    requests = stub_ai(:annotate_transaction) do
      flunk "expected at most #{times} AI request(s)" if requests.size > times
      answer
    end
  end

  def forbid_llm
    stub_ai(:annotate_transaction) { flunk "the AI should not be asked" }
  end

  def ready_suggestion(entry, source: "receipt", receipt_link: nil, status: "ready", hint: nil, **payload)
    TransactionAnnotationSuggestion.create!(
      entry: entry, family: @family, source: source, status: status, receipt_link: receipt_link, hint_text: hint,
      input_hash: Transaction::AnnotationSuggester.new(@family, user: @user).input_hash(source.to_sym, receipt_link: receipt_link, hint: hint),
      payload: { "confidence" => 0.9 }.merge(payload.stringify_keys)
    )
  end
end
