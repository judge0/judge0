program Greeting;
var name: string;
begin
  if eof(input) then name := 'world' else readln(name);
  writeln('hello, ', name);
end.
