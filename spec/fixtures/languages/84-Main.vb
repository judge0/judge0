Imports System
Module MainModule
    Sub Main()
        Dim name As String = Console.ReadLine()
        If name Is Nothing Then name = "world"
        Console.WriteLine("hello, " & name)
    End Sub
End Module
