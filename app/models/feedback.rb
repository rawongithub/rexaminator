class Feedback < ActiveRecord::Base

  CATEGORIES = {
                :bug        => 'I have found a bug in this question',
                :other      => 'I just want to comment this question'
               }

  belongs_to :question
  after_create_commit { Notifier.feedback_notification(self).deliver_later }
  validates :category, inclusion: { in: CATEGORIES.keys.map(&:to_s) }

  validates_presence_of :question_id
  validates_presence_of :category
  validates_presence_of :body
  validates_presence_of :author


  def self.category_options
    CATEGORIES.invert.sort
  end

end

