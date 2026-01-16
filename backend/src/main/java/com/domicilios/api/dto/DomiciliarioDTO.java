package com.domicilios.api.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.LocalDateTime;
import java.util.List;

/**
 * DTO para Domiciliario con lista de clientes asignados
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class DomiciliarioDTO {
    private Long id;
    private String documento;
    private String nombre;
    private String telefono;
    private String estado;
    private Double latitud;
    private Double longitud;
    private LocalDateTime updatedAt;
    private List<Long> clientesAsignados; // Lista de IDs de clientes asignados para 
}
    