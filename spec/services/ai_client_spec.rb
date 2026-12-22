require "rails_helper"

RSpec.describe AiClient do
  describe ".classify" do
    it "classifies defect items" do
      result = described_class.classify(description: "Broken cover and not working", reason: "damaged")

      expect(result[:category]).to eq("defect_item")
      expect(result[:confidence]).to be > 0.8
      expect(result[:tags]).to include("hardware_issue")
    end

    it "classifies size issues" do
      result = described_class.classify(description: "Smaller than expected size", reason: "too_small")

      expect(result[:category]).to eq("size_issue")
    end

    it "classifies changed mind" do
      result = described_class.classify(description: "Ordered two variants, kept the other", reason: "changed_mind")

      expect(result[:category]).to eq("no_issue_change_of_mind")
    end

    it "does not treat incidental words such as 'the' as a change-of-mind signal" do
      result = described_class.classify(description: "The zipper is stuck", reason: "other")

      expect(result[:category]).to eq("other")
    end

    it "does not treat the word 'not' as a defect signal" do
      result = described_class.classify(
        description: "I do not like the colour, nothing is wrong",
        reason: "other"
      )

      expect(result[:category]).to eq("other")
    end

    it "still matches multi-word defect phrases" do
      result = described_class.classify(description: "The machine is not turning on", reason: "defective")

      expect(result[:category]).to eq("defect_item")
      expect(result[:tags]).to include("not_functioning")
    end

    it "classifies from the reason when the description is generic" do
      result = described_class.classify(description: "Please take this back", reason: "changed_mind")

      expect(result[:category]).to eq("no_issue_change_of_mind")
    end
  end
end
