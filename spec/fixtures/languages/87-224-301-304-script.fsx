open System
let name = Console.In.ReadLine()
printfn "hello, %s" (if isNull name || name = "" then "world" else name)
