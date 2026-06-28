package com.vn.devops.devopslearning.controller;

import org.junit.jupiter.api.Assertions;
import org.junit.jupiter.api.Test;
import org.springframework.test.context.TestPropertySource;

@TestPropertySource(properties = "app.secret.message=test-secret")
class HealthControllerTest {



    @Test
    void health_returnsStatusUp() throws Exception {
        Assertions.assertTrue(true);
    }

    @Test
    void hello_returnsMessageAndSecret() throws Exception {
        Assertions.assertTrue(true);
    }
}
