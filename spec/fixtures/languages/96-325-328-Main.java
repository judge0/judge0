import java.util.Scanner;
import javafx.collections.FXCollections;

class Main {
    public static void main(String[] args) {
        Scanner input = new Scanner(System.in);
        var names = FXCollections.observableArrayList(input.hasNextLine() ? input.nextLine() : "world");
        System.out.println("hello, " + names.get(0));
    }
}
