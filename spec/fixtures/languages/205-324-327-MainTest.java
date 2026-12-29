import java.util.Scanner;
import org.junit.jupiter.api.Test;
import static org.junit.jupiter.api.Assertions.assertFalse;

class MainTest {
    @Test void greet() {
        Scanner input = new Scanner(System.in);
        String name = input.hasNextLine() ? input.nextLine() : "world";
        assertFalse(name.isEmpty());
        System.out.println("hello, " + name);
    }
}
