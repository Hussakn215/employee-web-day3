import org.junit.Test;
import static org.junit.Assert.assertEquals;
public class EmployeeTest {
    @Test public void returnsName() { assertEquals("Asha", new Employee().name()); }
}
