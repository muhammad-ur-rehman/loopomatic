class AiClient
  DEFECT_KEYWORDS = [
    "broken",
    "damaged",
    "defect",
    "defective",
    "faulty",
    "not working",
    "not turning",
    "malfunction",
    "broken cover"
  ].freeze

  SIZE_KEYWORDS = [
    "smaller",
    "larger",
    "bigger",
    "too small",
    "too large",
    "does not fit",
    "doesn't fit",
    "wrong size",
    "expected size"
  ].freeze

  CHANGED_MIND_KEYWORDS = [
    "changed my mind",
    "change of mind",
    "decided to keep",
    "keep the other",
    "ordered two",
    "no longer want",
    "do not want",
    "don't want"
  ].freeze

  def self.classify(description:, reason:)
    new(description: description, reason: reason).classify
  end

  def initialize(description:, reason:)
    @description = description.to_s.downcase
    @reason = reason.to_s.downcase
  end

  def classify
    category = determine_category
    {
      category: category,
      confidence: calculate_confidence(category),
      tags: determine_tags(category)
    }
  end

  private

  attr_reader :description, :reason

  def determine_category
    if matches_any?(DEFECT_KEYWORDS)
      "defect_item"
    elsif matches_any?(SIZE_KEYWORDS) || %w[too_small too_large].include?(reason)
      "size_issue"
    elsif matches_any?(CHANGED_MIND_KEYWORDS) || reason == "changed_mind"
      "no_issue_change_of_mind"
    else
      "other"
    end
  end

  def calculate_confidence(category)
    base_confidence = 0.85

    case category
    when "defect_item"
      base_confidence += 0.09 if reason == "damaged"
    when "size_issue"
      base_confidence += 0.03 if %w[too_small too_large].include?(reason)
    when "no_issue_change_of_mind"
      base_confidence += 0.06 if reason == "changed_mind"
    end

    [ base_confidence, 0.99 ].min
  end

  def determine_tags(category)
    tags = []

    case category
    when "defect_item"
      tags << "hardware_issue" if matches_any?([ "broken", "not working" ])
      tags << "not_functioning" if matches_any?([ "not turning", "not working" ])
      tags << "damaged" if matches_any?([ "damaged", "broken" ])
    when "size_issue"
      tags << "fit" if matches_any?([ "fit", "size" ])
      tags << "customer_expectation" if matches_any?([ "expected", "usually" ])
    when "no_issue_change_of_mind"
      tags << "no_defect"
    end

    tags.uniq
  end

  def matches_any?(keywords)
    keywords.any? { |keyword| phrase_match?(keyword) }
  end

  def phrase_match?(phrase)
    pattern = /\b#{Regexp.escape(phrase)}\b/
    description.match?(pattern)
  end
end
