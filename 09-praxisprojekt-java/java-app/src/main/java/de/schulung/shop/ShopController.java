package de.schulung.shop;

import java.math.BigDecimal;
import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
public class ShopController {

    private final PriceCalculator calculator = new PriceCalculator();

    @Value("${APP_VERSION:lokal}")
    private String version;

    @Value("${APP_ENV:lokal}")
    private String environment;

    @GetMapping("/")
    public Map<String, String> info() {
        return Map.of("app", "shop", "version", version, "environment", environment);
    }

    @GetMapping("/price")
    public Map<String, BigDecimal> price(@RequestParam BigDecimal net) {
        if (net.signum() < 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Preis darf nicht negativ sein");
        }
        return Map.of("net", net, "gross", calculator.gross(net));
    }
}
