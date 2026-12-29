name = fgetl(stdin);
if !ischar(name)
  name = 'world';
endif
printf('hello, %s\n', name);
