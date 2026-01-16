import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/cliente.dart';
import '../models/domiciliario.dart';
import 'api_service.dart';
import 'postgres_service.dart';

/// Servicio de datos unificado que selecciona automáticamente

class DataService {
  static final DataService _instance = DataService._internal();
  factory DataService() => _instance;
  DataService._internal();

  final ApiService _apiService = ApiService();
  final PostgresService _postgresService = PostgresService();

  /// Indica si estamos en web
  bool get esWeb => kIsWeb;

  /// Inicializa el servicio (conecta a PostgreSQL si es móvil)
  Future<void> inicializar() async {
    if (!esWeb) {
      await _postgresService.conectar();
    }
    print(
      'DataService inicializado. Plataforma: ${esWeb ? "Web (API)" : "Móvil (PostgreSQL)"}',
    );
  }

  /// Cierra las conexiones
  Future<void> cerrar() async {
    if (!esWeb) {
      await _postgresService.cerrar();
    }
  }

  /// Obtiene todos los domiciliarios con su estado
  Future<List<Domiciliario>> obtenerDomiciliarios() async {
    if (esWeb) {
      return await _apiService.obtenerDomiciliarios();
    } else {
      return await _postgresService.obtenerDomiciliarios();
    }
  }

  /// Obtiene un domiciliario por ID
  Future<Domiciliario?> obtenerDomiciliario(String id) async {
    if (esWeb) {
      return await _apiService.obtenerDomiciliario(id);
    } else {
      return await _postgresService.obtenerDomiciliarioPorId(id);
    }
  }

  /// Actualiza la ubicación de un domiciliario
  Future<void> actualizarUbicacionDomiciliario(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    if (esWeb) {
      await _apiService.actualizarUbicacionDomiciliario(
        domiciliarioId,
        latitud,
        longitud,
      );
    } else {
      await _postgresService.actualizarUbicacion(
        domiciliarioId,
        latitud,
        longitud,
      );
    }
  }

  /// Actualiza el estado de un domiciliario
  Future<void> actualizarEstadoDomiciliario(
    String domiciliarioId,
    String estado,
  ) async {
    if (esWeb) {
      await _apiService.actualizarEstadoDomiciliario(domiciliarioId, estado);
    } else {
      await _postgresService.actualizarEstadoDomiciliario(
        domiciliarioId,
        estado,
      );
    }
  }

  /// Obtiene todos los clientes
  Future<List<Cliente>> obtenerClientes() async {
    if (esWeb) {
      return await _apiService.obtenerClientes();
    } else {
      return await _postgresService.obtenerClientes();
    }
  }

  /// Obtiene los clientes pendientes de asignar
  Future<List<Cliente>> obtenerClientesPendientes() async {
    if (esWeb) {
      return await _apiService.obtenerClientesPendientes();
    } else {
      return await _postgresService.obtenerClientesPendientes();
    }
  }

  /// Obtiene un cliente por ID
  Future<Cliente?> obtenerCliente(String id) async {
    if (esWeb) {
      return await _apiService.obtenerCliente(id);
    } else {
      return await _postgresService.obtenerClientePorId(id);
    }
  }

  /// Alias para obtenerCliente (para compatibilidad)
  Future<Cliente?> obtenerClientePorId(String id) => obtenerCliente(id);

  /// Crea un nuevo cliente
  Future<Cliente> crearCliente(Cliente cliente) async {
    if (esWeb) {
      return await _apiService.crearCliente(cliente);
    } else {
      return await _postgresService.crearCliente(cliente);
    }
  }

  /// Actualiza un cliente
  Future<Cliente> actualizarCliente(Cliente cliente) async {
    if (esWeb) {
      return await _apiService.actualizarCliente(cliente);
    } else {
      return await _postgresService.actualizarCliente(cliente);
    }
  }

  /// Elimina un cliente
  Future<void> eliminarCliente(String id) async {
    if (esWeb) {
      await _apiService.eliminarCliente(id);
    } else {
      await _postgresService.eliminarCliente(id);
    }
  }

  /// Asigna un cliente a un domiciliario
  Future<void> asignarCliente(String domiciliarioId, String clienteId) async {
    if (esWeb) {
      await _apiService.asignarCliente(domiciliarioId, clienteId);
    } else {
      await _postgresService.asignarClienteADomiciliario(
        domiciliarioId,
        clienteId,
      );
    }
  }

  Future<void> asignarClienteADomiciliario(
    String domiciliarioId,
    String clienteId,
  ) => asignarCliente(domiciliarioId, clienteId);

  Future<void> actualizarCoordenadasCliente({
    required String clienteId,
    required double latitud,
    required double longitud,
  }) async {
    // Obtener el cliente actual y actualizar sus coordenadas
    final cliente = await obtenerCliente(clienteId);
    if (cliente != null) {
      cliente.latitud = latitud;
      cliente.longitud = longitud;
      await actualizarCliente(cliente);
    }
  }

  Future<void> marcarEntregado(String domiciliarioId, String clienteId) async {
    if (esWeb) {
      await _apiService.marcarEntregado(domiciliarioId, clienteId);
    } else {
      await _postgresService.marcarClienteComoEntregado(
        domiciliarioId,
        clienteId,
      );
    }
  }

  Future<void> despacharDomiciliario(String domiciliarioId) async {
    if (esWeb) {
      await _apiService.despacharDomiciliario(domiciliarioId);
    } else {
      await _postgresService.despacharDomiciliario(domiciliarioId);
    }
  }

  /// Obtiene los clientes asignados a un domiciliario
  Future<List<Cliente>> obtenerClientesAsignados(String domiciliarioId) async {
    if (esWeb) {
      return await _apiService.obtenerClientesAsignados(domiciliarioId);
    } else {
      return await _postgresService.obtenerClientesAsignados(domiciliarioId);
    }
  }

  /// Guarda una ubicación de tracking
  Future<void> guardarUbicacionTracking(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    if (esWeb) {
      await _apiService.guardarUbicacionTracking(
        domiciliarioId,
        latitud,
        longitud,
      );
    } else {
      await _postgresService.guardarUbicacionTracking(
        domiciliarioId,
        latitud,
        longitud,
      );
    }
  }

  Future<List<Map<String, dynamic>>> obtenerHistorialUbicaciones(
    String domiciliarioId, {
    int limite = 100,
  }) async {
    if (esWeb) {
      return await _apiService.obtenerHistorialUbicaciones(
        domiciliarioId,
        limite: limite,
      );
    } else {
      return await _postgresService.obtenerHistorialUbicaciones(
        domiciliarioId,
        limite: limite,
      );
    }
  }

  Future<void> limpiarUbicacionesAntiguas() async {
    if (!esWeb) {
      // En móvil lo hacemos localmente, en web lo hace el backend automáticamente
      await _postgresService.limpiarUbicacionesAntiguas();
    }
  }
}
