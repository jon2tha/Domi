package com.domicilios.api.controller;

import com.domicilios.api.dto.DomiciliarioDTO;
import com.domicilios.api.dto.UbicacionRequest;
import com.domicilios.api.model.Domiciliario;
import com.domicilios.api.service.DomiciliarioService;
import com.domicilios.api.service.UbicacionService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controlador REST para Domiciliarios
 * Base URL: /api/domiciliarios
 */
@RestController
@RequestMapping("/api/domiciliarios")
@RequiredArgsConstructor
public class DomiciliarioController {

    private final DomiciliarioService domiciliarioService;
    private final UbicacionService ubicacionService;

    /**
     * GET /api/domiciliarios
     * Obtiene todos los domiciliarios con sus clientes asignados
     */
    @GetMapping
    public List<DomiciliarioDTO> obtenerTodos() {
        return domiciliarioService.obtenerTodosConAsignaciones();
    }

    /**
     * GET /api/domiciliarios/disponibles
     * Obtiene domiciliarios que pueden recibir asignaciones
     */
    @GetMapping("/disponibles")
    public List<Domiciliario> obtenerDisponibles() {
        return domiciliarioService.obtenerDisponibles();
    }

    /**
     * GET /api/domiciliarios/{id}
     * Obtiene un domiciliario por ID
     */
    @GetMapping("/{id}")
    public ResponseEntity<Domiciliario> obtenerPorId(@PathVariable Long id) {
        return domiciliarioService.obtenerPorId(id)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    /**
     * POST /api/domiciliarios
     * Crea un nuevo domiciliario
     */
    @PostMapping
    public Domiciliario crear(@RequestBody Domiciliario domiciliario) {
        return domiciliarioService.guardar(domiciliario);
    }

    /**
     * PUT /api/domiciliarios/{id}
     * Actualiza un domiciliario
     */
    @PutMapping("/{id}")
    public ResponseEntity<Domiciliario> actualizar(@PathVariable Long id, @RequestBody Domiciliario domiciliario) {
        return domiciliarioService.obtenerPorId(id)
            .map(existing -> {
                domiciliario.setId(id);
                return ResponseEntity.ok(domiciliarioService.guardar(domiciliario));
            })
            .orElse(ResponseEntity.notFound().build());
    }

    /**
     * PATCH /api/domiciliarios/{id}/ubicacion
     * Actualiza la ubicación de un domiciliario
     */
    @PatchMapping("/{id}/ubicacion")
    public ResponseEntity<Domiciliario> actualizarUbicacion(
            @PathVariable Long id,
            @RequestBody UbicacionRequest request) {
        try {
            Domiciliario updated = domiciliarioService.actualizarUbicacion(
                id, 
                request.getLatitud(), 
                request.getLongitud(),
                request.getEstado()
            );
            
            // También guardar en tracking
            ubicacionService.guardarUbicacion(id, request.getLatitud(), request.getLongitud());
            
            return ResponseEntity.ok(updated);
        } catch (RuntimeException e) {
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * PATCH /api/domiciliarios/{id}/estado
     * Cambia el estado de un domiciliario
     */
    @PatchMapping("/{id}/estado")
    public ResponseEntity<Domiciliario> cambiarEstado(
            @PathVariable Long id,
            @RequestBody Map<String, String> body) {
        try {
            Domiciliario updated = domiciliarioService.cambiarEstado(id, body.get("estado"));
            return ResponseEntity.ok(updated);
        } catch (RuntimeException e) {
            return ResponseEntity.notFound().build();
        }
    }
}
