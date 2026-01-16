package com.domicilios.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.time.LocalDateTime;

/**
 * Entidad UbicacionTracking - historial de ubicaciones de domiciliarios
 */
@Entity
@Table(name = "ubicaciones_tracking", schema = "domicilios")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class UbicacionTracking {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_ubicacion")
    private Long id;

    @Column(name = "domiciliario_id")
    private Long domiciliarioId;

    @Column(name = "latitud", nullable = false)
    private Double latitud;

    @Column(name = "longitud", nullable = false)
    private Double longitud;
    
    @Column(name = "created_at")
    private LocalDateTime createdAt;

   

    @PrePersist
    public void prePersist() {
        this.createdAt = LocalDateTime.now();
    }
}
