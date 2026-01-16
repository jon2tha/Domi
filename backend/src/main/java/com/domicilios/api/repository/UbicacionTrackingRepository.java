package com.domicilios.api.repository;

import com.domicilios.api.model.UbicacionTracking;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;

/**
 * Repositorio para operaciones CRUD de UbicacionTracking
 */
@Repository
public interface UbicacionTrackingRepository extends JpaRepository<UbicacionTracking, Long> {
    
  
    @Query("SELECT u FROM UbicacionTracking u WHERE u.domiciliarioId = :domId AND u.createdAt > :desde ORDER BY u.createdAt DESC")
    List<UbicacionTracking> findByDomiciliarioIdAndCreatedAtAfter(
        @Param("domId") Long domiciliarioId, 
        @Param("desde") LocalDateTime desde
    );
    
    /**
     * Obtiene las últimas N ubicaciones de un domiciliario
     */
    List<UbicacionTracking> findTop100ByDomiciliarioIdOrderByCreatedAtDesc(Long domiciliarioId);
    
   
    @Modifying
    @Transactional
    @Query("DELETE FROM UbicacionTracking u WHERE u.createdAt < :antes")
    void deleteByCreatedAtBefore(@Param("antes") LocalDateTime antes);
    
    /**
     * Cuenta ubicaciones de un domiciliario
     */
    long countByDomiciliarioId(Long domiciliarioId);
}
