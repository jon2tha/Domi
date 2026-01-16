package com.domicilios.api;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Aplicación principal de la API de Domicilios
 * Provee endpoints REST para Flutter Web
 */
@SpringBootApplication
@EnableScheduling
public class DomiciliosApiApplication {

    public static void main(String[] args) {
        SpringApplication.run(DomiciliosApiApplication.class, args);
    }
}
