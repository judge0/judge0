using System;
using System.IO;
using NUnit.Framework;

public class Greeting {
    [Test] public void ReadsName() {
        string name = File.ReadAllText("/box/submission.stdin").TrimEnd();
        if (name.Length == 0) name = "world";
        Assert.That(name, Is.Not.Empty);
        TestContext.Progress.WriteLine("hello, " + name);
    }
}
