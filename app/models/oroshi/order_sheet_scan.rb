# frozen_string_literal: true

# One scanned or photographed order sheet: the file, its reading state, and the rows
# a person checks before they become orders. Archiving is separate from the status.
class Oroshi::OrderSheetScan < ApplicationRecord
  belongs_to :layout, class_name: "Oroshi::OrderSheetLayout", optional: true, inverse_of: :scans
  belongs_to :uploaded_by, class_name: "::User", optional: true
  belongs_to :confirmed_by, class_name: "::User", optional: true
  has_many :items, -> { order(:position, :id) }, class_name: "Oroshi::OrderSheetScanItem", foreign_key: :scan_id,
                                                 inverse_of: :scan, dependent: :delete_all
  has_many :readings, class_name: "Oroshi::OrderSheetReading", foreign_key: :scan_id, inverse_of: :scan,
                      dependent: :delete_all

  has_one_attached :file

  attribute :excluded_sections, default: -> { [] }
  attribute :raw_extraction, default: -> { {} }
  attribute :meta, default: -> { {} }
  attribute :confirm_snapshot, default: -> { [] }

  enum :status, %w[pending processing ready_for_review confirmed failed].index_by(&:itself), validate: true

  validates :file, presence: true, on: :create
  validates :date_source, inclusion: { in: %w[manual sheet filename] }, allow_nil: true

  scope :kept, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }
  scope :newest_first, -> { order(created_at: :desc, id: :desc) }

  # A job that has been silent this long is taken to be lost.
  STALE_AFTER = 10.minutes

  def archived? = archived_at.present?

  # Whether "read again" is offered. Never for a confirmed sheet.
  def rereadable?
    return true if ready_for_review? || failed?

    (pending? && updated_at < STALE_AFTER.ago) ||
      (processing? && (extraction_started_at || updated_at) < STALE_AFTER.ago)
  end

  # Queues a first or repeated read; a repeat replaces the rows. False when not allowed,
  # or when another request got there first.
  def request_extraction!
    return false unless (pending? && extraction_token.nil?) || rereadable?

    token = SecureRandom.uuid
    claimed = self.class.where(id: id, status: status, extraction_token: extraction_token)
                        .update_all(status: "pending", extraction_token: token, extraction_started_at: nil,
                                    error_code: nil, updated_at: Time.current)
    return false unless claimed == 1

    reload
    Oroshi::OrderSheetExtractJob.perform_later(id, token)
    true
  end
end
