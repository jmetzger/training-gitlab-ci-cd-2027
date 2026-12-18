package de.schulung.shop;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;

import java.math.BigDecimal;
import org.junit.jupiter.api.Test;

class PriceCalculatorTest {

    private final PriceCalculator calculator = new PriceCalculator();

    @Test
    void addsVat() {
        assertEquals(new BigDecimal("119.00"), calculator.gross(new BigDecimal("100")));
    }

    @Test
    void roundsToCents() {
        assertEquals(new BigDecimal("1.18"), calculator.gross(new BigDecimal("0.99")));
    }

    @Test
    void rejectsNegativePrice() {
        assertThrows(IllegalArgumentException.class, () -> calculator.gross(new BigDecimal("-1")));
    }
}
