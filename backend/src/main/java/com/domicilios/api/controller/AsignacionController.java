package com.domicilios.api.controller;

import com.domicilios.api.dto.AsignacionRequest;
import com.domicilios.api.model.Asignacion;
import com.domicilios.api.model.Domiciliario;
import com.domicilios.api.service.AsignacionService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controlador REST para Asignaciones
 * Base URL: /api/asignaciones
 */
@RestController
@RequestMapping("/api/asignaciones")
@RequiredArgsConstructor
public class AsignacionController {

    private final AsignacionService asignacionService;

    /**
     * POST /api/asignaciones
     * Asigna un cliente a un domiciliario
     * Body: { "domiciliarioId": 1, "clienteId": 5 }
     */
    @PostMapping
    public ResponseEntity<?> asignarCliente(@RequestBody AsignacionRequest request) {
        try {
            Asignacion asignacion = asignacionService.asignarCliente(
                request.getDomiciliarioId(), 
                request.getClienteId()
            );
            return ResponseEntity.ok(asignacion);
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    @GetMapping("/domiciliario/{id}")
    public List<Asignacion> obtenerAsignaciones(@PathVariable Long id) {
        return asignacionService.obtenerAsignacionesPendientes(id);
    }

    /**
     * POST /api/asignaciones/entregar
     * Marca un cliente como entregado
     * Body: { "domiciliarioId": 1, "clienteId": 5 }
     */
    @PostMapping("/entregar")
    public ResponseEntity<?> marcarEntregado(@RequestBody AsignacionRequest request) {
        try {
            asignacionService.marcarEntregado(
                request.getDomiciliarioId(), 
                request.getClienteId()
            );
            return ResponseEntity.ok(Map.of("mensaje", "Entrega registrada correctamente"));
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

    /**
     * POST /api/asignaciones/despachar/{domiciliarioId}
     * Despacha a un domiciliario
     */
    @PostMapping("/despachar/{domiciliarioId}")
    public ResponseEntity<?> despachar(@PathVariable Long domiciliarioId) {
        try {
            Domiciliario dom = asignacionService.despacharDomiciliario(domiciliarioId);
            return ResponseEntity.ok(dom);
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }

   
    @DeleteMapping
    public ResponseEntity<?> quitarAsignacion(@RequestBody AsignacionRequest request) {
        try {
            asignacionService.quitarAsignacion(
                request.getDomiciliarioId(), 
                request.getClienteId()
            );
            return ResponseEntity.ok(Map.of("mensaje", "Asignación eliminada"));
        } catch (RuntimeException e) {
            return ResponseEntity.badRequest().body(Map.of("error", e.getMessage()));
        }
    }
}
