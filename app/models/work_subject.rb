class WorkSubject < ApplicationRecord
  # Associations
  belongs_to :work
  belongs_to :subject

  # Validations
  validates :work_id, uniqueness: { scope: :subject_id }
end
