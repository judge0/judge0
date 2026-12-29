name <- readLines(file("stdin"), n = 1, warn = FALSE)
cat("hello, ", if (length(name)) name else "world", "\n", sep = "")
