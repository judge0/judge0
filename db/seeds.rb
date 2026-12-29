languages = JSON.parse(File.read('/usr/local/share/judge0/languages/languages.json'))
raise 'The compiler image has no active languages' unless languages.any? { |row| row.fetch('is_archived') == false }

ActiveRecord::Base.transaction(requires_new: true) do
  # Serialize catalog replacements when several API servers start together.
  Language.connection.execute('LOCK TABLE languages IN SHARE ROW EXCLUSIVE MODE')
  Language.unscoped.delete_all
  Language.unscoped.create!(languages)
  Language.connection.reset_pk_sequence!(Language.table_name)
end
