require "test_helper"

class Ai::Generations::AnnotateTransactionTest < ActiveSupport::TestCase
  ai_capsule!

  setup do
    @family = families(:dylan_family)
    @user = users(:family_admin)
    use_ai_routes
  end

  test "parses the answer, string lists and comma-separated rule tags included" do
    value = generation.coerce(
      "name" => "Apfelentkerner", "tag_names" => [ "Küche", "" ], "receipt_total" => "12.5", "confidence" => 0.9,
      "split" => [ { "name" => "Küche", "amount" => 7, "category_name" => "Kitchen", "tag_names" => [], "notes" => nil } ],
      "rule_proposal" => { "conditions" => [ { "field" => "name", "operator" => "like", "value" => "EON" } ],
                           "actions" => [ { "field" => "tags", "value" => "Strom, Fix" } ] }
    )

    assert_equal "Apfelentkerner", value.name
    assert_equal [ "Küche" ], value.tag_names
    assert_equal 12.5, value.receipt_total
    assert_equal [ "Küche" ], value.split.map(&:name)
    assert_equal [ { "field" => "tags", "value" => %w[Strom Fix] } ], value.rule_proposal.actions
  end

  test "an answer that is no object or has none of the fields is unusable" do
    assert_raises(Ai::Error::InvalidOutput) { generation.coerce([ 1, 2 ]) }
    assert_raises(Ai::Error::InvalidOutput) { generation.coerce("error" => "unable") }
  end

  test "renders the prompt's rules and message, with the JSON shape for OpenAI-style routes" do
    requests = stub_ai(:annotate_transaction, returns: { name: "Corer", tag_names: [] })

    result = generation.call

    assert result.success?
    assert_equal "Corer", result.value.name
    assert_includes requests.first.instructions, "You annotate one bank transaction"
    assert_includes requests.first.instructions, "Output JSON only"
    assert_includes requests.first.input, "USER HINT:\ncorer"
  end

  private
    def generation
      prompt = Transaction::AnnotationPrompt.new(
        transaction: { name: "AMAZON" }, receipt_text: nil, hint: "corer", examples: [], categories: [ "Kitchen" ],
        merchants: [], tags: [ "Küche" ], locale: "en", content_locale: "de"
      )
      Ai::Generations::AnnotateTransaction.new(prompt:, family: @family, user: @user)
    end
end
