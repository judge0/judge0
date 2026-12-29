IFS= read -r name || name=world
printf 'hello, %s\n' "$name"
