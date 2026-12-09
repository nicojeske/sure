# The monthly review's proposal for one transaction (fork): name, merchant,
# category, tags, notes and possibly a split, read from its receipt's OCR text
# and/or a typed hint. Transaction::AnnotationPrompt writes the prompt and
# parses the answer; Transaction::AnnotationSuggester runs this in a job and
# resolves the names to the family's records.
class Ai::Generations::AnnotateTransaction < Ai::Generation
  feature :annotate_transaction
  prompt "annotate_transaction"
  schema_name "transaction_annotation"

  # Names are raw model output; split is nil or an array of Split, and
  # rule_proposal nil or a RuleProposal (for a hint that asks for a rule).
  Annotation = Data.define(
    :name, :merchant_name, :category_name, :tag_names, :notes,
    :receipt_total, :split, :confidence, :rationale, :rule_proposal
  ) do
    def initialize(rule_proposal: nil, **attributes) = super
  end
  Split = Data.define(:name, :amount, :category_name, :tag_names, :notes)
  # conditions are { "field", "operator", "value" } and actions { "field",
  # "value" } hashes (value a list for tags).
  RuleProposal = Data.define(:conditions, :actions)

  TEXT = { type: %w[string null] }.freeze
  NUMBER = { type: %w[number null] }.freeze
  NAMES = { type: "array", items: { type: "string" } }.freeze

  SCHEMA = {
    type: "object",
    properties: {
      name: TEXT, merchant_name: TEXT, category_name: TEXT, tag_names: NAMES, notes: TEXT,
      receipt_total: NUMBER,
      split: {
        type: %w[array null],
        items: {
          type: "object",
          properties: { name: TEXT, amount: NUMBER, category_name: TEXT, tag_names: NAMES, notes: TEXT },
          required: %w[name amount category_name tag_names notes],
          additionalProperties: false
        }
      },
      confidence: NUMBER,
      rationale: TEXT,
      rule_proposal: {
        type: %w[object null],
        properties: {
          conditions: {
            type: "array",
            items: {
              type: "object",
              properties: { field: TEXT, operator: TEXT, value: TEXT },
              required: %w[field operator value],
              additionalProperties: false
            }
          },
          actions: {
            type: "array",
            items: {
              type: "object",
              properties: { field: TEXT, value: TEXT },
              required: %w[field value],
              additionalProperties: false
            }
          }
        },
        required: %w[conditions actions],
        additionalProperties: false
      }
    },
    required: Transaction::AnnotationPrompt::OUTPUT_KEYS,
    additionalProperties: false
  }.freeze
  schema SCHEMA

  # prompt: a Transaction::AnnotationPrompt.
  def initialize(prompt:, family:, user: nil)
    super(family:, user:)
    @prompt = prompt
  end

  def prompt_locals = { prompt: @prompt }

  # The answer as an Annotation. Lists of plain strings and the rule proposal's
  # loose shapes are parsed by the prompt, not by Ai::Schema, which keeps only
  # objects in arrays.
  def coerce(json)
    json = json.first if json.is_a?(Array) && json.one?
    raise Ai::Error::InvalidOutput, "expected a JSON object, got #{json.class.name.downcase}" unless json.is_a?(Hash)
    raise Ai::Error::InvalidOutput, "the answer has none of the schema's fields" if (json.keys.map(&:to_s) & Transaction::AnnotationPrompt::OUTPUT_KEYS).empty?

    Transaction::AnnotationPrompt.annotation_from(json)
  end
end
