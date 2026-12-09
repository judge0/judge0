class AddPostExecutionFilesystemToSubmission < ActiveRecord::Migration[5.2]
  def change
    add_column :submissions, :post_execution_filesystem, :binary
  end
end
