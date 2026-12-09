package de.training;

public class Greeter {

    public String greet(String name) {
        if (name == null || name.isBlank()) {
            return "Hallo Welt!";
        }
        return "Hallo " + name + "!";
    }
}
