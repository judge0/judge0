<?php
$name = fgets(STDIN);
echo 'hello, ', $name === false ? 'world' : trim($name), "\n";
