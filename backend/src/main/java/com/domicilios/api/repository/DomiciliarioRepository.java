package com.domicilios.api.repository;

import com.domicilios.api.model.Domiciliario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * Repositorio para operaciones CRUD de Domiciliario
 */
@Repository
public interface DomiciliarioRepository extends JpaRepository<Domiciliario, Long> {
    
    /**
     * Busca domiciliarios por estado
     */
    List<Domiciliario> findByEstado(String estado);
    
    /**
     * Busca domiciliario por documento
     */
    Domiciliario findByDocumento(String documento);
    
    /**
     * Busca domiciliarios disponibles
     */
    List<Domiciliario> findByEstadoIn(List<String> estados);
}
