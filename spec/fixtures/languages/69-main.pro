:- initialization(main).
main :-
    write('hello, '), get_char(C),
    (C = end_of_file -> write(world); copy_line(C)), nl, halt.
copy_line('\n') :- !.
copy_line(end_of_file) :- !.
copy_line(C) :- put_char(C), get_char(Next), copy_line(Next).
