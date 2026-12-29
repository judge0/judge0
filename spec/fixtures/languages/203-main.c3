module greeting;
import std::io;

fn void main()
{
    String name = io::treadline() ?? "world";
    io::printfn("hello, %s", name);
}
