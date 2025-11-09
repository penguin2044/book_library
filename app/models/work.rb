class Work < ApplicationRecord
  # Associations
  belongs_to :author
  has_many :editions, dependent: :destroy
  has_many :work_subjects, dependent: :destroy
  has_many :subjects, through: :work_subjects

  # Validation
  validates :title, presence: true
  validates :ol_id, uniqueness: true, allow_blank: true
  validates :first_publish_year, numericality: { greater_than: 0 }, allow_nil: true
end
