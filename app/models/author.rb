class Author < ApplicationRecord
  # Associations
  has_many :works, dependent: :destroy
  has_many :editions, through: :works
  
  # Validation
  validates :name, presence: true
  validates :ol_id, uniqueness: true, allow_blank: true
end
