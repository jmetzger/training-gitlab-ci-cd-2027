package de.schulung.shop;

import java.math.BigDecimal;
import java.math.RoundingMode;

public class PriceCalculator {

    private static final BigDecimal VAT = new BigDecimal("1.19");

    public BigDecimal gross(BigDecimal net) {
        if (net.signum() < 0) {
            throw new IllegalArgumentException("Preis darf nicht negativ sein");
        }
        return net.multiply(VAT).setScale(2, RoundingMode.HALF_UP);
    }
}
