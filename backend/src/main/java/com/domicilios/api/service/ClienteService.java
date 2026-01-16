package com.domicilios.api.service;

import com.domicilios.api.model.Cliente;
import com.domicilios.api.repository.AsignacionRepository;
import com.domicilios.api.repository.ClienteRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * Servicio para lógica de negocio de Clientes
 */
@Service
@RequiredArgsConstructor
public class ClienteService {

    private final ClienteRepository clienteRepository;
    private final AsignacionRepository asignacionRepository;

    /**
     * Obtiene todos los clientes
     */
    public List<Cliente> obtenerTodos() {
        return clienteRepository.findAll();
    }

    /**
     * Obtiene un cliente por ID
     */
    public Optional<Cliente> obtenerPorId(Long id) {
        return clienteRepository.findById(id);
    }

    /**
     * Obtiene clientes pendientes (no asignados a ningún domiciliario)
     */
    public List<Cliente> obtenerClientesPendientes() {
        List<Long> clientesAsignados = asignacionRepository.findClienteIdsAsignados();
        
        return clienteRepository.findAll().stream()
            .filter(c -> !clientesAsignados.contains(c.getId()))
            .filter(c -> c.getNombre() != null && !c.getNombre().isEmpty())
            .filter(c -> c.getDireccion() != null && !c.getDireccion().isEmpty())
            .collect(Collectors.toList());
    }

    /**
     * Guarda un cliente
     */
    public Cliente guardar(Cliente cliente) {
        return clienteRepository.save(cliente);
    }

 
    public Cliente actualizarCoordenadas(Long id, Double latitud, Double longitud) {
        return clienteRepository.findById(id)
            .map(cliente -> {
                cliente.setLatitud(latitud);
                cliente.setLongitud(longitud);
                return clienteRepository.save(cliente);
            })
            .orElseThrow(() -> new RuntimeException("Cliente no encontrado: " + id));
    }

    /**
     * Elimina un cliente
     */
    public void eliminar(Long id) {
        clienteRepository.deleteById(id);
    }

    /**
     * Busca clientes por nombre
     */
    public List<Cliente> buscarPorNombre(String nombre) {
        return clienteRepository.findByNombreContainingIgnoreCase(nombre);
    }
}
