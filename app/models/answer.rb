class Answer < ActiveRecord::Base

  belongs_to :question

  validates :body, :presence => true


  def accurate?(bool)
    self.correct == bool
  end

end

