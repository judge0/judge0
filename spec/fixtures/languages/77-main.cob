identification division.
program-id. greeting.
data division.
working-storage section.
01 guest-name pic x(256).
procedure division.
    accept guest-name from stdin
    if guest-name = spaces move 'world' to guest-name end-if
    display 'hello, ' function trim(guest-name)
    stop run.
