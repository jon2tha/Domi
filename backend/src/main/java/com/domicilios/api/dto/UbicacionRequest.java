package com.domicilios.api.dto;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;


 
@Data
@NoArgsConstructor
@AllArgsConstructor
public class UbicacionRequest {
    private Double latitud;
    private Double longitud;
    private String estado;
}
