Declare Function getchar Cdecl Alias "getchar" () As Long

Dim guest As String
Dim ch As Long = getchar()
While ch >= 0 And ch <> 10
    guest &= Chr(ch)
    ch = getchar()
Wend
If guest = "" Then guest = "world"
Print "hello, " & guest
