package com.domicilios.api.controller;

import com.domicilios.api.model.UbicacionTracking;
import com.domicilios.api.service.UbicacionService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controlador REST para Tracking de Ubicaciones
 * Base URL: /api/ubicaciones
 */
@RestController
@RequestMapping("/api/ubicaciones")
@RequiredArgsConstructor
public class UbicacionController {

    private final UbicacionService ubicacionService;

    /**
     * POST /api/ubicaciones
     * Guarda una nueva ubicación de tracking
     * Body: { "domiciliarioId": 1, "latitud": 4.0857, "longitud": -76.1989 }
     */
    @PostMapping
    public UbicacionTracking guardarUbicacion(@RequestBody Map<String, Object> body) {
        Long domiciliarioId = Long.parseLong(body.get("domiciliarioId").toString());
        Double latitud = Double.parseDouble(body.get("latitud").toString());
        Double longitud = Double.parseDouble(body.get("longitud").toString());
        
        return ubicacionService.guardarUbicacion(domiciliarioId, latitud, longitud);
    }

    /**
     * GET /api/ubicaciones/domiciliario/{id}
     * Obtiene historial de ubicaciones (últimas 24 horas)
     */
    @GetMapping("/domiciliario/{id}")
    public List<UbicacionTracking> obtenerHistorial(@PathVariable Long id) {
        return ubicacionService.obtenerHistorial(id);
    }

    /**
     * GET /api/ubicaciones/domiciliario/{id}/ultimas
     * Obtiene las últimas 100 ubicaciones
     */
    @GetMapping("/domiciliario/{id}/ultimas")
    public List<UbicacionTracking> obtenerUltimas(@PathVariable Long id) {
        return ubicacionService.obtenerUltimasUbicaciones(id);
    }

   
    @DeleteMapping("/limpiar")
    public ResponseEntity<Map<String, String>> limpiar() {
        ubicacionService.limpiarUbicacionesAntiguas();
        return ResponseEntity.ok(Map.of("mensaje", "Ubicaciones antiguas eliminadas"));
    }
}
