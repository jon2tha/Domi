package com.domicilios.api.model;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;
import java.time.LocalDateTime;

/**
 * Entidad Asignacion - relaciona domiciliarios con clientes
 */
@Entity
@Table(name = "asignaciones", schema = "domicilios")
@Data
@NoArgsConstructor
@AllArgsConstructor
public class Asignacion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_asignacion")
    private Long id;

    @Column(name = "domiciliario_id")
    private Long domiciliarioId;

    @Column(name = "cliente_id")
    private Long clienteId;

    @Column(name = "estado", length = 20)
    private String estado = "pendiente";

    @Column(name = "orden")
    private Integer orden = 1;

    @Column(name = "entregado_at")
    private LocalDateTime entregadoAt;

    @ManyToOne(fetch = FetchType.EAGER) // se carga junto con la asignacion 
    @JoinColumn(name = "domiciliario_id", insertable = false, updatable = false) // muchos clientes a un domiciliario
    private Domiciliario domiciliario;

    @ManyToOne(fetch = FetchType.EAGER) // se carga junto con la asignacion 
    @JoinColumn(name = "cliente_id", insertable = false, updatable = false)// no se puede modificar ya que es clave foranea
    private Cliente cliente;
}
