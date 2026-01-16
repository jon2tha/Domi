package com.domicilios.api.repository;

import com.domicilios.api.model.Asignacion;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * Repositorio para operaciones CRUD de Asignacion
 */
@Repository
public interface AsignacionRepository extends JpaRepository<Asignacion, Long> {
    
    /**
     * Obtiene asignaciones pendientes de un domiciliario ordenadas por orden
     */
    List<Asignacion> findByDomiciliarioIdAndEstadoOrderByOrdenAsc(Long domiciliarioId, String estado);
    
    /**
     * Obtiene todas las asignaciones de un domiciliario
     */
    List<Asignacion> findByDomiciliarioIdOrderByOrdenAsc(Long domiciliarioId);
    
    /**
     * Cuenta asignaciones pendientes de un domiciliario
     */
    long countByDomiciliarioIdAndEstado(Long domiciliarioId, String estado);
    
    /**
     * Verifica si un cliente ya está asignado
     */
    boolean existsByClienteIdAndEstado(Long clienteId, String estado);
    
    /**
     * Obtiene el máximo orden de un domiciliario
     */
    @Query("SELECT COALESCE(MAX(a.orden), 0) FROM Asignacion a WHERE a.domiciliarioId = :domId AND a.estado = 'pendiente'")
    Integer findMaxOrdenByDomiciliarioId(@Param("domId") Long domiciliarioId);
    
    /**
     * Busca asignación por domiciliario y cliente
     */
    Asignacion findByDomiciliarioIdAndClienteIdAndEstado(Long domiciliarioId, Long clienteId, String estado);
    
    /**
     * Obtiene IDs de clientes asignados (pendientes)
     */
    @Query("SELECT a.clienteId FROM Asignacion a WHERE a.estado = 'pendiente'")
    List<Long> findClienteIdsAsignados();
}
