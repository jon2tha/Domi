package com.domicilios.api.service;

import com.domicilios.api.dto.DomiciliarioDTO;
import com.domicilios.api.model.Asignacion;
import com.domicilios.api.model.Domiciliario;
import com.domicilios.api.repository.AsignacionRepository;
import com.domicilios.api.repository.DomiciliarioRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * Servicio para lógica de negocio de Domiciliarios
 */
@Service
@RequiredArgsConstructor
public class DomiciliarioService {

    private final DomiciliarioRepository domiciliarioRepository;
    private final AsignacionRepository asignacionRepository;

    /**
     * Obtiene todos los domiciliarios con sus clientes asignados
     * Incluye clientes pendientes Y entregados para que no vuelvan a aparecer en el mapa
     */
    public List<DomiciliarioDTO> obtenerTodosConAsignaciones() {
        List<Domiciliario> domiciliarios = domiciliarioRepository.findAll();
        
        return domiciliarios.stream().map(dom -> {
            // Obtener TODAS las asignaciones (pendientes y entregadas) para este domiciliario
            List<Asignacion> asignacionesPendientes = asignacionRepository
                .findByDomiciliarioIdAndEstadoOrderByOrdenAsc(dom.getId(), "pendiente");
            List<Asignacion> asignacionesEntregadas = asignacionRepository
                .findByDomiciliarioIdAndEstadoOrderByOrdenAsc(dom.getId(), "entregado");
            
        
            List<Long> clienteIds = new java.util.ArrayList<>();
            asignacionesPendientes.forEach(a -> clienteIds.add(a.getClienteId()));
            asignacionesEntregadas.forEach(a -> clienteIds.add(a.getClienteId()));
            
            return new DomiciliarioDTO(
                dom.getId(),
                dom.getDocumento(),
                dom.getNombre(),
                dom.getTelefono(),
                dom.getEstado(),
                dom.getLatitud(),
                dom.getLongitud(),
                dom.getUpdatedAt(),
                clienteIds
            );
        }).collect(Collectors.toList());
    }

    /**
     * Obtiene un domiciliario por ID
     */
    public Optional<Domiciliario> obtenerPorId(Long id) {
        return domiciliarioRepository.findById(id);
    }

    /**
     * Obtiene domiciliarios disponibles
     */
    public List<Domiciliario> obtenerDisponibles() {
        return domiciliarioRepository.findByEstadoIn(List.of("disponible", "en_ruta", "despachado"));
    }

    /**
     * Actualiza ubicación de un domiciliario
     */
    public Domiciliario actualizarUbicacion(Long id, Double latitud, Double longitud, String estado) {
        return domiciliarioRepository.findById(id)
            .map(dom -> {
                dom.setLatitud(latitud);
                dom.setLongitud(longitud);
                if (estado != null) {
                    dom.setEstado(estado);
                }
                dom.setUpdatedAt(LocalDateTime.now());
                return domiciliarioRepository.save(dom);
            })
            .orElseThrow(() -> new RuntimeException("Domiciliario no encontrado: " + id));
    }

    /**
     * Guarda un domiciliario
     */
    public Domiciliario guardar(Domiciliario domiciliario) {
        return domiciliarioRepository.save(domiciliario);
    }

    /**
     * Cambia el estado de un domiciliario
     */
    public Domiciliario cambiarEstado(Long id, String nuevoEstado) {
        return domiciliarioRepository.findById(id)
            .map(dom -> {
                dom.setEstado(nuevoEstado);
                return domiciliarioRepository.save(dom);
            })
            .orElseThrow(() -> new RuntimeException("Domiciliario no encontrado: " + id));
    }
}
