class ReturnRequest < ApplicationRecord
  enum :decision, {
    pending: "pending",
    approved: "approved",
    rejected: "rejected",
    manual_review: "manual_review"
  }, suffix: true, default: "pending"

  enum :resolution, {
    none: "none",
    refund: "refund",
    exchange: "exchange",
    store_credit: "store_credit"
  }, prefix: true, default: "none"

  validates :order_id, presence: true
  validates :customer_id, presence: true
  validates :order_value_cents, numericality: { greater_than: 0 }
  validates :currency, presence: true
  validates :reason, presence: true
  validates :description, presence: true

  attr_accessor :metadata_input

  validate :metadata_must_be_an_object

  private

  def metadata_must_be_an_object
    return if metadata.nil? || metadata.is_a?(Hash)

    errors.add(:metadata, "must be a JSON object")
  end
end
