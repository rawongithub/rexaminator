class AddCategoryIdToQuestions < ActiveRecord::Migration[4.2]
  def self.up
    add_column :questions, :category_id, :integer
  end

  def self.down
    remove_column :questions, :category_id
  end
end
