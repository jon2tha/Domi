import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/cliente.dart';
import '../models/domiciliario.dart';

/// Servicio HTTP para comunicarse con el backend Spring Boot
class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  // URL base del backend Spring Boot
  // En desarrollo local usar localhost, en producción cambiar a la IP del servidor
  static const String _baseUrl = 'http://localhost:8080/api';

  /// Headers comunes para las peticiones
  Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  };

  /// Obtiene todos los domiciliarios con su estado y clientes asignados
  Future<List<Domiciliario>> obtenerDomiciliarios() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/domiciliarios'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => _domiciliarioFromJson(json)).toList();
      } else {
        throw Exception(
          'Error al obtener domiciliarios: ${response.statusCode}',
        );
      }
    } catch (e) {
      print(' Error en obtenerDomiciliarios: $e');
      rethrow;
    }
  }

  /// Obtiene un domiciliario por su ID
  Future<Domiciliario?> obtenerDomiciliario(String id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/domiciliarios/$id'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return _domiciliarioFromJson(json.decode(response.body));
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception(
          'Error al obtener domiciliario: ${response.statusCode}',
        );
      }
    } catch (e) {
      print(' Error en obtenerDomiciliario: $e');
      rethrow;
    }
  }

  /// Actualiza la ubicación de un domiciliario
  Future<void> actualizarUbicacionDomiciliario(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/domiciliarios/$domiciliarioId/ubicacion'),
        headers: _headers,
        body: json.encode({'latitud': latitud, 'longitud': longitud}),
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Error al actualizar ubicación: ${response.statusCode}',
        );
      }
    } catch (e) {
      print('Error en actualizarUbicacionDomiciliario: $e');
      rethrow;
    }
  }

  /// Actualiza el estado de un domiciliario
  Future<void> actualizarEstadoDomiciliario(
    String domiciliarioId,
    String estado,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/domiciliarios/$domiciliarioId'),
        headers: _headers,
        body: json.encode({'estado': estado}),
      );

      if (response.statusCode != 200) {
        throw Exception('Error al actualizar estado: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en actualizarEstadoDomiciliario: $e');
      rethrow;
    }
  }

  /// Obtiene todos los clientes
  Future<List<Cliente>> obtenerClientes() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/clientes'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => _clienteFromJson(json)).toList();
      } else {
        throw Exception('Error al obtener clientes: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en obtenerClientes: $e');
      rethrow;
    }
  }

  /// Obtiene los clientes pendientes de asignar
  Future<List<Cliente>> obtenerClientesPendientes() async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/clientes/pendientes'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => _clienteFromJson(json)).toList();
      } else {
        throw Exception(
          'Error al obtener clientes pendientes: ${response.statusCode}',
        );
      }
    } catch (e) {
      print(' Error en obtenerClientesPendientes: $e');
      rethrow;
    }
  }

  /// Obtiene un cliente por su ID
  Future<Cliente?> obtenerCliente(String id) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/clientes/$id'),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        return _clienteFromJson(json.decode(response.body));
      } else if (response.statusCode == 404) {
        return null;
      } else {
        throw Exception('Error al obtener cliente: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en obtenerCliente: $e');
      rethrow;
    }
  }

  /// Crea un nuevo cliente
  Future<Cliente> crearCliente(Cliente cliente) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/clientes'),
        headers: _headers,
        body: json.encode({
          'nombre': cliente.nombre,
          'direccion': cliente.direccion,
          'telefono': cliente.telefono,
          'documento': cliente.documento,
          'latitud': cliente.latitud,
          'longitud': cliente.longitud,
        }),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return _clienteFromJson(json.decode(response.body));
      } else {
        throw Exception('Error al crear cliente: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en crearCliente: $e');
      rethrow;
    }
  }

  /// Actualiza un cliente existente
  Future<Cliente> actualizarCliente(Cliente cliente) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/clientes/${cliente.id}'),
        headers: _headers,
        body: json.encode({
          'nombre': cliente.nombre,
          'direccion': cliente.direccion,
          'telefono': cliente.telefono,
          'documento': cliente.documento,
          'latitud': cliente.latitud,
          'longitud': cliente.longitud,
        }),
      );

      if (response.statusCode == 200) {
        return _clienteFromJson(json.decode(response.body));
      } else {
        throw Exception('Error al actualizar cliente: ${response.statusCode}');
      }
    } catch (e) {
      print('Error en actualizarCliente: $e');
      rethrow;
    }
  }

  /// Elimina un cliente
  Future<void> eliminarCliente(String id) async {
    try {
      final response = await http.delete(
        Uri.parse('$_baseUrl/clientes/$id'),
        headers: _headers,
      );

      if (response.statusCode != 200 && response.statusCode != 204) {
        throw Exception('Error al eliminar cliente: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en eliminarCliente: $e');
      rethrow;
    }
  }

  /// Asigna un cliente a un domiciliario
  Future<void> asignarCliente(String domiciliarioId, String clienteId) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/asignaciones'),
        headers: _headers,
        body: json.encode({
          'domiciliarioId': int.parse(domiciliarioId),
          'clienteId': int.parse(clienteId),
        }),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error al asignar cliente: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en asignarCliente: $e');
      rethrow;
    }
  }

  /// Marca un cliente como entregado
  Future<void> marcarEntregado(String domiciliarioId, String clienteId) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/asignaciones/$domiciliarioId/entregar/$clienteId'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception(
          'Error al marcar como entregado: ${response.statusCode}',
        );
      }
    } catch (e) {
      print(' Error en marcarEntregado: $e');
      rethrow;
    }
  }

  /// Despacha a un domiciliario
  Future<void> despacharDomiciliario(String domiciliarioId) async {
    try {
      final response = await http.put(
        Uri.parse('$_baseUrl/asignaciones/$domiciliarioId/despachar'),
        headers: _headers,
      );

      if (response.statusCode != 200) {
        throw Exception('Error al despachar: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en despacharDomiciliario: $e');
      rethrow;
    }
  }

  /// Obtiene los clientes asignados a un domiciliario
  Future<List<Cliente>> obtenerClientesAsignados(String domiciliarioId) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/asignaciones/domiciliario/$domiciliarioId/clientes',
        ),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((json) => _clienteFromJson(json)).toList();
      } else {
        throw Exception(
          'Error al obtener clientes asignados: ${response.statusCode}',
        );
      }
    } catch (e) {
      print(' Error en obtenerClientesAsignados: $e');
      rethrow;
    }
  }

  /// Guarda la ubicación de tracking
  Future<void> guardarUbicacionTracking(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/ubicaciones'),
        headers: _headers,
        body: json.encode({
          'domiciliarioId': int.parse(domiciliarioId),
          'latitud': latitud,
          'longitud': longitud,
        }),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Error al guardar ubicación: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en guardarUbicacionTracking: $e');
      rethrow;
    }
  }

  /// Obtiene el historial de ubicaciones de un domiciliario
  Future<List<Map<String, dynamic>>> obtenerHistorialUbicaciones(
    String domiciliarioId, {
    int limite = 100,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$_baseUrl/ubicaciones/domiciliario/$domiciliarioId?limite=$limite',
        ),
        headers: _headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data
            .map(
              (item) => {
                'latitud': item['latitud'],
                'longitud': item['longitud'],
                'createdAt': item['createdAt'],
              },
            )
            .toList();
      } else {
        throw Exception('Error al obtener historial: ${response.statusCode}');
      }
    } catch (e) {
      print(' Error en obtenerHistorialUbicaciones: $e');
      rethrow;
    }
  }

  /// Convierte JSON a Domiciliario
  Domiciliario _domiciliarioFromJson(Map<String, dynamic> json) {
    // Parsear clientes asignados si vienen en el JSON
    List<String> clientesAsignados = [];
    if (json['clientesAsignados'] != null) {
      clientesAsignados = (json['clientesAsignados'] as List)
          .map((id) => id.toString())
          .toList();
    }

    return Domiciliario(
      id: json['id']?.toString() ?? '',
      nombre: json['nombre'],
      latitud: (json['latitud'] ?? 0).toDouble(),
      longitud: (json['longitud'] ?? 0).toDouble(),
      estado: json['estado'] ?? 'disponible',
      clientesAsignados: clientesAsignados,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'])
          : null,
    );
  }

  /// Convierte JSON a Cliente
  Cliente _clienteFromJson(Map<String, dynamic> json) {
    return Cliente(
      id: json['idCliente']?.toString() ?? json['id']?.toString() ?? '',
      nombre: json['nombre'] ?? '',
      direccion: json['direccion'] ?? '',
      telefono: json['telefono'] ?? '',
      documento: json['documento'] ?? '',
      latitud: json['latitud']?.toDouble(),
      longitud: json['longitud']?.toDouble(),
    );
  }
}
