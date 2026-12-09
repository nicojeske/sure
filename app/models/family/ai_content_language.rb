# The family-wide language the AI writes stored values in (transaction names,
# notes, split names, new merchant names, bill names), independent of each
# member's interface language. Blank means "same as the interface language".
module Family::AiContentLanguage
  extend ActiveSupport::Concern

  # Shown in the language itself, so the option list reads the same to every
  # member whatever their interface language is.
  NATIVE_NAMES = {
    "ca" => "Català",
    "de" => "Deutsch",
    "en" => "English",
    "es" => "Español",
    "fr" => "Français",
    "hu" => "Magyar",
    "it" => "Italiano",
    "nb" => "Norsk bokmål",
    "nl" => "Nederlands",
    "pl" => "Polski",
    "pt-BR" => "Português (Brasil)",
    "pt-PT" => "Português (Portugal)",
    "ro" => "Română",
    "ru" => "Русский",
    "tr" => "Türkçe",
    "uk" => "Українська",
    "vi" => "Tiếng Việt",
    "zh-CN" => "简体中文",
    "zh-TW" => "繁體中文"
  }.freeze

  # English names for prompts, where a bare locale code is easy to overlook.
  PROMPT_NAMES = {
    "ca" => "Catalan", "de" => "German", "en" => "English", "es" => "Spanish", "fr" => "French",
    "hu" => "Hungarian", "it" => "Italian", "nb" => "Norwegian Bokmål", "nl" => "Dutch", "pl" => "Polish",
    "pt-BR" => "Brazilian Portuguese", "pt-PT" => "European Portuguese", "ro" => "Romanian", "ru" => "Russian",
    "tr" => "Turkish", "uk" => "Ukrainian", "vi" => "Vietnamese", "zh-CN" => "Simplified Chinese",
    "zh-TW" => "Traditional Chinese"
  }.freeze

  # "German (de)"; the bare code for a locale without a name.
  def self.prompt_language(locale)
    name = PROMPT_NAMES[locale.to_s]
    name ? "#{name} (#{locale})" : locale.to_s
  end

  def self.locales
    I18n.available_locales.map(&:to_s) & LanguagesHelper::SUPPORTED_LOCALES
  end

  # [label, locale] pairs, sorted by label.
  def self.options
    locales.map { |locale| [ NATIVE_NAMES.fetch(locale, locale), locale ] }.sort_by(&:first)
  end

  included do
    normalizes :ai_content_language, with: ->(value) { value.presence }

    validates :ai_content_language, inclusion: { in: ->(_family) { Family::AiContentLanguage.locales } }, allow_nil: true
  end

  # The language `user` reads AI explanations in: their interface language.
  def ai_interface_locale_for(user)
    (user&.locale.presence || locale.presence || I18n.default_locale).to_s
  end

  # The language AI-written stored values are in when `user` runs the AI.
  def ai_content_locale_for(user)
    ai_content_language.presence || ai_interface_locale_for(user)
  end
end
