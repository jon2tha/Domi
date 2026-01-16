package com.domicilios.api.service;

import com.domicilios.api.model.Asignacion;
import com.domicilios.api.model.Domiciliario;
import com.domicilios.api.repository.AsignacionRepository;
import com.domicilios.api.repository.DomiciliarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Servicio para lógica de negocio de Asignaciones
 */
@Service
@RequiredArgsConstructor
public class AsignacionService {

    private final AsignacionRepository asignacionRepository;
    private final DomiciliarioRepository domiciliarioRepository;

    /**
     * Asigna un cliente a un domiciliario
     */
    @Transactional
    public Asignacion asignarCliente(Long domiciliarioId, Long clienteId) {
        // Verificar si ya está asignado
        if (asignacionRepository.existsByClienteIdAndEstado(clienteId, "pendiente")) {
            throw new RuntimeException("El cliente ya está asignado a otro domiciliario");
        }

        // Obtener el siguiente orden
        Integer maxOrden = asignacionRepository.findMaxOrdenByDomiciliarioId(domiciliarioId);
        int nuevoOrden = (maxOrden != null ? maxOrden : 0) + 1;

        // Crear asignación
        Asignacion asignacion = new Asignacion();
        asignacion.setDomiciliarioId(domiciliarioId);
        asignacion.setClienteId(clienteId);
        asignacion.setOrden(nuevoOrden);
        asignacion.setEstado("pendiente");

        Asignacion saved = asignacionRepository.save(asignacion);

        // Actualizar estado del domiciliario a 'en_ruta'
        domiciliarioRepository.findById(domiciliarioId).ifPresent(dom -> {
            dom.setEstado("en_ruta");
            domiciliarioRepository.save(dom);
        });

        return saved;
    }

    /**
     * Marca un cliente como entregado
     */
    @Transactional
    public void marcarEntregado(Long domiciliarioId, Long clienteId) {
        Asignacion asignacion = asignacionRepository
            .findByDomiciliarioIdAndClienteIdAndEstado(domiciliarioId, clienteId, "pendiente");

        if (asignacion == null) {
            throw new RuntimeException("Asignación no encontrada");
        }

        asignacion.setEstado("entregado");
        asignacion.setEntregadoAt(LocalDateTime.now());
        asignacionRepository.save(asignacion);

        // Verificar si quedan asignaciones pendientes
        long pendientes = asignacionRepository.countByDomiciliarioIdAndEstado(domiciliarioId, "pendiente");

        if (pendientes == 0) {
            // Liberar al domiciliario
            domiciliarioRepository.findById(domiciliarioId).ifPresent(dom -> {
                dom.setEstado("disponible");
                domiciliarioRepository.save(dom);
            });
        }
    }

    /**
     * Obtiene asignaciones pendientes de un domiciliario
     */
    public List<Asignacion> obtenerAsignacionesPendientes(Long domiciliarioId) {
        return asignacionRepository.findByDomiciliarioIdAndEstadoOrderByOrdenAsc(domiciliarioId, "pendiente");
    }

    /**
     * Despacha a un domiciliario (cambia estado a despachado)
     */
    @Transactional
    public Domiciliario despacharDomiciliario(Long domiciliarioId) {
        return domiciliarioRepository.findById(domiciliarioId)
            .map(dom -> {
                dom.setEstado("despachado");
                return domiciliarioRepository.save(dom);
            })
            .orElseThrow(() -> new RuntimeException("Domiciliario no encontrado"));
    }

    /**
     * Quita un cliente de la lista de asignaciones
     */
    @Transactional
    public void quitarAsignacion(Long domiciliarioId, Long clienteId) {
        Asignacion asignacion = asignacionRepository
            .findByDomiciliarioIdAndClienteIdAndEstado(domiciliarioId, clienteId, "pendiente");

        if (asignacion != null) {
            asignacionRepository.delete(asignacion);
        }

        // Verificar si quedan asignaciones
        long pendientes = asignacionRepository.countByDomiciliarioIdAndEstado(domiciliarioId, "pendiente");
        if (pendientes == 0) {
            domiciliarioRepository.findById(domiciliarioId).ifPresent(dom -> {
                dom.setEstado("disponible");
                domiciliarioRepository.save(dom);
            });
        }
    }
}
