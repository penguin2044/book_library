class Edition < ApplicationRecord
  # Associations
  belongs_to :work

  # Validation
  validates :title, presence: true
  validates :isbn, uniqueness: true, allow_blank: true
  validates :pages, numericality: { greater_than: 0 }, allow_nil: true
end
