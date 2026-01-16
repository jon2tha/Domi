package com.domicilios.api.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/**
 * DTO para solicitudes de asignación
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class AsignacionRequest {
    private Long domiciliarioId;
    private Long clienteId;
}
