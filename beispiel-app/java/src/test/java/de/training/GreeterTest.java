package de.training;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class GreeterTest {

    private final Greeter greeter = new Greeter();

    @Test
    void greetsByName() {
        assertEquals("Hallo Anna!", greeter.greet("Anna"));
    }

    @Test
    void greetsWorldWithoutName() {
        assertEquals("Hallo Welt!", greeter.greet(null));
        assertEquals("Hallo Welt!", greeter.greet("  "));
    }
}
