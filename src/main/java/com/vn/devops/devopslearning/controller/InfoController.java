package com.vn.devops.devopslearning.controller;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.net.InetAddress;
import java.net.UnknownHostException;
import java.util.Map;

@RestController
@RequestMapping("/info")
public class InfoController {

    @GetMapping
    public Map<String, String> info() throws UnknownHostException {
        return Map.of(
                "app", "devops-learning",
                "version", "0.0.1-SNAPSHOT",
                "hostname", InetAddress.getLocalHost().getHostName(),
                "java", System.getProperty("java.version")
        );
    }
}
