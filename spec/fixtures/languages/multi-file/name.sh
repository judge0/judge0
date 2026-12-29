IFS= read -r name || name=world
printf '%s\n' "$name"
