# == Schema Information
#
# Table name: events
#
#  id               :bigint           not null, primary key
#  description      :text
#  end_date         :date             not null
#  google_form_url  :string
#  location         :string
#  result_published :boolean          default(FALSE), not null
#  start_date       :date             not null
#  title            :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
class Event < ApplicationRecord

  has_many :results, dependent: :destroy
  has_many :error_logs, dependent: :destroy
  has_one_attached :cover_image, dependent: :purge_later
  has_many_attached :gallery_images, dependent: :purge_later



  validates :title, :start_date, :end_date, presence: true
end
