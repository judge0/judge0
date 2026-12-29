package main

import (
	"bufio"
	"fmt"
	"os"
)

func main() {
	name := "world"
	input := bufio.NewScanner(os.Stdin)
	if input.Scan() {
		name = input.Text()
	}
	fmt.Println("hello, " + name)
}
