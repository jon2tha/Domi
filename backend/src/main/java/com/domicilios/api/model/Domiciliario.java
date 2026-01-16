package com.domicilios.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.time.LocalDateTime;

/**
 * Entidad Domiciliario - representa un repartidor
 */
@Entity
@Table(name = "domiciliarios", schema = "domicilios")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Domiciliario {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_domiciliario")
    private Long id;

    @Column(name = "documento", length = 20)
    private String documento;

    @Column(name = "nombre", length = 100)
    private String nombre;

    @Column(name = "telefono", length = 20)
    private String telefono;

    @Column(name = "estado", length = 20)
    private String estado = "disponible";

    @Column(name = "latitud")
    private Double latitud;

    @Column(name = "longitud")
    private Double longitud;

    @Column(name = "updated_at")
    private LocalDateTime updatedAt;
    
     @PrePersist
    @PreUpdate
    public void updateTimestamp() {
        this.updatedAt = LocalDateTime.now();
    }

}
  