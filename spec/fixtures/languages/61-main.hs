main :: IO ()
main = do
  input <- getContents
  putStrLn ("hello, " ++ head (lines input ++ ["world"]))
