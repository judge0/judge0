name = case IO.read(:stdio, :line) do
  :eof -> "world"
  line -> String.trim(line)
end
IO.puts("hello, " <> name)
