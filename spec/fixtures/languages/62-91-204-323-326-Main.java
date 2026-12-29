import java.util.Scanner;

class Main {
    public static void main(String[] args) {
        Scanner input = new Scanner(System.in);
        System.out.println("hello, " + (input.hasNextLine() ? input.nextLine() : "world"));
    }
}
