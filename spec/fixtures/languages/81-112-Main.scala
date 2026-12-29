object Main {
  def main(args: Array[String]): Unit = {
    println("hello, " + Option(scala.io.StdIn.readLine()).getOrElse("world"))
  }
}
