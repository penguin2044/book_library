class Subject < ApplicationRecord
  # Associations
  has_many :work_subjects, dependent: :destroy
  has_many :works, through: :work_subjects

  # Validation
  validates :name, presence: true, uniqueness: true
end
