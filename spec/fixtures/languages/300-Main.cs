#if !NET11_0
#error Missing .NET 11 target framework symbol
#endif

using System;
using System.Globalization;

class Program {
    static void Main() {
        if ("i".ToUpper(CultureInfo.GetCultureInfo("tr-TR")) != "\u0130") {
            throw new InvalidOperationException("Expected Turkish casing from ICU");
        }
        Console.WriteLine("hello, " + (Console.ReadLine() ?? "world"));
    }
}
