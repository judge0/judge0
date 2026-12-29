#!/usr/bin/env escript
main(_) ->
    Name = case io:get_line("") of
        eof -> "world";
        Line -> string:trim(Line)
    end,
    io:format("hello, ~s~n", [Name]).
