package com.domicilios.api.service;

import com.domicilios.api.model.UbicacionTracking;
import com.domicilios.api.repository.UbicacionTrackingRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Servicio para tracking de ubicaciones
 */
@Service
@RequiredArgsConstructor
public class UbicacionService {

    private final UbicacionTrackingRepository ubicacionRepository;

    /**
     * Guarda una ubicación de tracking
     */
    public UbicacionTracking guardarUbicacion(Long domiciliarioId, Double latitud, Double longitud) {
        UbicacionTracking ubicacion = new UbicacionTracking();
        ubicacion.setDomiciliarioId(domiciliarioId);
        ubicacion.setLatitud(latitud);
        ubicacion.setLongitud(longitud);
        ubicacion.setCreatedAt(LocalDateTime.now());
        
        return ubicacionRepository.save(ubicacion);
    }

    /**
     * Obtiene historial de ubicaciones (últimas 24 horas)
     */
    public List<UbicacionTracking> obtenerHistorial(Long domiciliarioId) {
        LocalDateTime desde = LocalDateTime.now().minusHours(24);
        return ubicacionRepository.findByDomiciliarioIdAndCreatedAtAfter(domiciliarioId, desde);
    }

    /**
     * Obtiene las últimas 100 ubicaciones
     */
    public List<UbicacionTracking> obtenerUltimasUbicaciones(Long domiciliarioId) {
        return ubicacionRepository.findTop100ByDomiciliarioIdOrderByCreatedAtDesc(domiciliarioId);
    }

    /**
     * Se ejecuta automáticamente cada hora
     */
    @Scheduled(fixedRate = 3600000) // Cada hora
    public void limpiarUbicacionesAntiguas() {
        LocalDateTime antes = LocalDateTime.now().minusHours(24);
        ubicacionRepository.deleteByCreatedAtBefore(antes);
        System.out.println(" Ubicaciones antiguas eliminadas");
    }
}
