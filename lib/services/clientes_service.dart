import 'dart:async';
import '../models/cliente.dart';
import 'location_service.dart';
import 'data_service.dart';

/// Servicio para manejar operaciones de clientes usando PostgreSQL
class ClientesService {
  final DataService _dataService = DataService();
  final LocationService _locationService = LocationService();

  /// Stream de clientes pendientes (sin asignar a ningún domiciliario)
  /// Usa polling cada 3 segundos para simular tiempo real
  Stream<List<Cliente>> obtenerClientesPendientes() {
    return Stream.periodic(
      const Duration(seconds: 3),
      (_) => null,
    ).asyncMap((_) => _cargarClientesPendientes()).asBroadcastStream();
  }

  /// Carga clientes que no están asignados a ningún domiciliario
  Future<List<Cliente>> _cargarClientesPendientes() async {
    try {
      final clientes = await _dataService.obtenerClientes();
      final domiciliarios = await _dataService.obtenerDomiciliarios();

      // Obtener todos los IDs de clientes asignados
      final Set<String> clientesAsignados = {};
      for (final dom in domiciliarios) {
        clientesAsignados.addAll(dom.clientesAsignados);
      }

      // Filtrar clientes que NO están asignados
      return clientes
          .where(
            (c) =>
                !clientesAsignados.contains(c.id) &&
                c.nombre.isNotEmpty &&
                c.direccion.isNotEmpty,
          )
          .toList();
    } catch (e) {
      print('Error cargando clientes pendientes: $e');
      return [];
    }
  }

  /// Obtiene todos los clientes
  Future<List<Cliente>> obtenerTodosLosClientes() async {
    return await _dataService.obtenerClientes();
  }

  /// Obtiene un cliente por ID
  Future<Cliente?> obtenerClientePorId(String id) async {
    try {
      return await _dataService.obtenerClientePorId(id);
    } catch (e) {
      print('Error obteniendo cliente: $e');
      return null;
    }
  }

  /// Geocodifica la dirección de un cliente si no tiene coordenadas
  Future<Cliente> geocodificarCliente(Cliente cliente) async {
    if (cliente.tieneCoordenadas()) {
      return cliente;
    }

    final coordenadas = await _locationService.obtenerCoordenadasDeDireccion(
      cliente.direccion,
    );

    if (coordenadas != null) {
      cliente.latitud = coordenadas.latitude;
      cliente.longitud = coordenadas.longitude;
    }

    return cliente;
  }

  /// Geocodifica múltiples clientes
  Future<List<Cliente>> geocodificarClientes(List<Cliente> clientes) async {
    List<Cliente> clientesGeocoded = [];

    for (var cliente in clientes) {
      if (!cliente.tieneCoordenadas()) {
        final clienteGeocoded = await geocodificarCliente(cliente);
        clientesGeocoded.add(clienteGeocoded);

        await Future.delayed(const Duration(milliseconds: 300));
      } else {
        clientesGeocoded.add(cliente);
      }
    }

    return clientesGeocoded;
  }
}
