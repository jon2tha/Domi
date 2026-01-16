package com.domicilios.api.repository;

import com.domicilios.api.model.Cliente;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;

/**
 * Repositorio para operaciones CRUD de Cliente
 */
@Repository
public interface ClienteRepository extends JpaRepository<Cliente, Long> {
    
    /**
     * Busca clientes por nombre 
     */
    List<Cliente> findByNombreContainingIgnoreCase(String nombre);
    
    /**
     * Busca cliente por documento
     */
    Cliente findByDocumento(String documento);
    
    /**
     * Busca clientes que tienen coordenadas
     */
    List<Cliente> findByLatitudIsNotNullAndLongitudIsNotNull();
}
