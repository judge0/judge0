use std::io;

fn main() {
    let mut name = String::new();
    let count = io::stdin().read_line(&mut name).unwrap();
    println!("hello, {}", if count == 0 { "world" } else { name.trim() });
}
