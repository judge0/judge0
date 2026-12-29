let name = try read_line () with End_of_file -> "world" in
Printf.printf "hello, %s\n" name
