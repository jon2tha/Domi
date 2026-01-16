package com.domicilios.api.controller;

import com.domicilios.api.model.Cliente;
import com.domicilios.api.service.ClienteService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

/**
 * Controlador REST para Clientes
 * Base URL: /api/clientes
 */
@RestController
@RequestMapping("/api/clientes")
@RequiredArgsConstructor
public class ClienteController {

    private final ClienteService clienteService;

    /**
     * GET /api/clientes
     * Obtiene todos los clientes
     */
    @GetMapping
    public List<Cliente> obtenerTodos() {
        return clienteService.obtenerTodos();
    }

    /**
     * GET /api/clientes/pendientes
     * Obtiene clientes no asignados a ningún domiciliario
     */
    @GetMapping("/pendientes")
    public List<Cliente> obtenerPendientes() {
        return clienteService.obtenerClientesPendientes();
    }

    /**
     * GET /api/clientes/{id}
     * Obtiene un cliente por ID
     */
    @GetMapping("/{id}")
    public ResponseEntity<Cliente> obtenerPorId(@PathVariable Long id) {
        return clienteService.obtenerPorId(id)
            .map(ResponseEntity::ok)
            .orElse(ResponseEntity.notFound().build());
    }

    /**
     * GET /api/clientes/buscar?nombre=xxx
     * Busca clientes por nombre
     */
    @GetMapping("/buscar")
    public List<Cliente> buscarPorNombre(@RequestParam String nombre) {
        return clienteService.buscarPorNombre(nombre);
    }

    /**
     * POST /api/clientes
     * Crea un nuevo cliente
     */
    @PostMapping
    public Cliente crear(@RequestBody Cliente cliente) {
        return clienteService.guardar(cliente);
    }

    /**
     * PUT /api/clientes/{id}
     * Actualiza un cliente
     */
    @PutMapping("/{id}")
    public ResponseEntity<Cliente> actualizar(@PathVariable Long id, @RequestBody Cliente cliente) {
        return clienteService.obtenerPorId(id)
            .map(existing -> {
                cliente.setId(id);
                return ResponseEntity.ok(clienteService.guardar(cliente));
            })
            .orElse(ResponseEntity.notFound().build());
    }

    /**
     * PATCH /api/clientes/{id}/coordenadas
     * Actualiza solo las coordenadas de un cliente
     */
    @PatchMapping("/{id}/coordenadas")
    public ResponseEntity<Cliente> actualizarCoordenadas(
            @PathVariable Long id,
            @RequestBody Map<String, Double> coordenadas) {
        try {
            Cliente updated = clienteService.actualizarCoordenadas(
                id, 
                coordenadas.get("latitud"), 
                coordenadas.get("longitud")
            );
            return ResponseEntity.ok(updated);
        } catch (RuntimeException e) {
            return ResponseEntity.notFound().build();
        }
    }

    /**
     * DELETE /api/clientes/{id}
     * Elimina un cliente
     */
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> eliminar(@PathVariable Long id) {
        if (clienteService.obtenerPorId(id).isPresent()) {
            clienteService.eliminar(id);
            return ResponseEntity.noContent().build();
        }
        return ResponseEntity.notFound().build();
    }
}
