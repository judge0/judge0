import std.stdio;
import std.string;

void main() {
    auto name = stdin.readln().strip();
    writeln("hello, ", name.length ? name : "world");
}
