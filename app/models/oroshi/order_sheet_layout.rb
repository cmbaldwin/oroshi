# frozen_string_literal: true

# A printable order grid (注文票). `grid` is the only stored form; its sections are
# compiled in memory. At most one layout is active, and a layout that is active or was
# used by a scan can no longer be redrawn: copy it to a new version instead.
class Oroshi::OrderSheetLayout < ApplicationRecord
  belongs_to :created_by, class_name: "::User", optional: true
  has_many :scans, class_name: "Oroshi::OrderSheetScan", foreign_key: :layout_id, inverse_of: :layout,
                   dependent: :nullify

  attribute :grid, default: -> { {} }

  validates :version, presence: true, uniqueness: true, format: { with: /\Av[1-9]\d*\z/, allow_blank: true }
  validates :name, length: { maximum: 80 }
  validates :active, uniqueness: true, if: :active?
  validates :active, absence: true, if: :archived?
  validate :grid_unlocked, on: :update

  scope :kept, -> { where(archived_at: nil) }
  scope :archived, -> { where.not(archived_at: nil) }

  def self.current
    find_by(active: true)
  end

  def self.next_version
    "v#{pluck(:version).map { |v| v.delete_prefix("v").to_i }.max.to_i + 1}"
  end

  def archived? = archived_at.present?

  # Makes this the one printed and read layout. Callers check the grid first.
  def publish!
    transaction do
      self.class.where(active: true).where.not(id: id).update_all(active: false, updated_at: Time.current)
      update!(active: true)
    end
  end

  def locked?
    active_in_database || scans.exists?
  end

  private

  def grid_unlocked
    errors.add(:grid, :locked) if grid_changed? && locked?
  end
end
