package de.schulung.shop;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.test.web.servlet.MockMvc;

@SpringBootTest
@AutoConfigureMockMvc
class ShopControllerTest {

    @Autowired
    private MockMvc mvc;

    @Test
    void priceReturnsGross() throws Exception {
        mvc.perform(get("/price").param("net", "100"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.gross").value(119.00));
    }

    @Test
    void negativePriceIsBadRequest() throws Exception {
        mvc.perform(get("/price").param("net", "-5"))
                .andExpect(status().isBadRequest());
    }
}
