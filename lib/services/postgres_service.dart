import 'package:postgres/postgres.dart';
import '../models/cliente.dart';
import '../models/domiciliario.dart';

/// Servicio para conectar Flutter directamente a PostgreSQL

class PostgresService {
  static final PostgresService _instance = PostgresService._internal();
  factory PostgresService() => _instance;
  PostgresService._internal();

  Connection? _connection;

  // Configuracion de PostgreSQL
  static const String _host = '192.168.10.244';
  static const int _port = 5432;
  static const String _database = 'postgres';
  static const String _username = 'Qsoft';
  static const String _password = '05740574';

  /// Conecta a la base de datos PostgreSQL
  Future<void> conectar() async {
    if (_connection != null) return;

    try {
      _connection = await Connection.open(
        Endpoint(
          host: _host,
          port: _port,
          database: _database,
          username: _username,
          password: _password,
        ),
        settings: ConnectionSettings(sslMode: SslMode.disable),
      );
      print(' Conectado a PostgreSQL');
    } catch (e) {
      print(' Error conectando a PostgreSQL: $e');
      rethrow;
    }
  }

  /// Verifica si está conectado
  bool get estaConectado => _connection != null;

  /// Cierra la conexión
  Future<void> cerrar() async {
    await _connection?.close();
    _connection = null;
  }

  /// Obtiene todos los clientes de la base de datos
  Future<List<Cliente>> obtenerClientes() async {
    await conectar();

    final result = await _connection!.execute(
      'SELECT id_cliente, documento, nombre, direccion, telefono, latitud, longitud FROM domicilios.clientes ORDER BY nombre',
    );

    return result.map((row) {
      return Cliente(
        id: row[0].toString(),
        documento: row[1] as String? ?? '',
        nombre: row[2] as String? ?? '',
        direccion: row[3] as String? ?? '',
        telefono: row[4] as String? ?? '',
        latitud: (row[5] as num?)?.toDouble(),
        longitud: (row[6] as num?)?.toDouble(),
      );
    }).toList();
  }

  /// Actualiza las coordenadas de un cliente
  Future<void> actualizarCoordenadasCliente({
    required int clienteId,
    required double latitud,
    required double longitud,
  }) async {
    await conectar();

    await _connection!.execute(
      Sql.named(
        'UPDATE domicilios.clientes SET latitud = @lat, longitud = @lng WHERE id_cliente = @id',
      ),
      parameters: {'id': clienteId, 'lat': latitud, 'lng': longitud},
    );
  }

  // ============================================================
  // DOMICILIARIOS
  // ============================================================

  /// Obtiene todos los domiciliarios
  Future<List<Domiciliario>> obtenerDomiciliarios() async {
    await conectar();

    final result = await _connection!.execute(
      'SELECT id_domiciliario, documento, nombre, telefono, estado, latitud, longitud FROM domicilios.domiciliarios ORDER BY nombre',
    );

    List<Domiciliario> domiciliarios = [];
    for (final row in result) {
      final domiciliarioId = row[0] as int;

      // Obtener clientes asignados
      final asignaciones = await _connection!.execute(
        Sql.named('''
          SELECT c.id_cliente FROM domicilios.asignaciones a 
          JOIN domicilios.clientes c ON a.cliente_id = c.id_cliente 
          WHERE a.domiciliario_id = @domId AND a.estado = 'pendiente'
          ORDER BY a.orden
        '''),
        parameters: {'domId': domiciliarioId},
      );

      domiciliarios.add(
        Domiciliario(
          id: domiciliarioId.toString(),
          nombre: row[2] as String?,
          latitud: (row[5] as num?)?.toDouble() ?? 0.0,
          longitud: (row[6] as num?)?.toDouble() ?? 0.0,
          estado: row[4] as String? ?? 'disponible',
          clientesAsignados: asignaciones.map((r) => r[0].toString()).toList(),
        ),
      );
    }

    return domiciliarios;
  }

  /// Actualiza la ubicación de un domiciliario
  Future<void> actualizarUbicacionDomiciliario({
    required int domiciliarioId,
    required double latitud,
    required double longitud,
    String estado = 'disponible',
  }) async {
    await conectar();

    await _connection!.execute(
      Sql.named('''
        UPDATE domicilios.domiciliarios 
        SET latitud = @lat, longitud = @lng, estado = @estado, updated_at = NOW() 
        WHERE id_domiciliario = @id
      '''),
      parameters: {
        'id': domiciliarioId,
        'lat': latitud,
        'lng': longitud,
        'estado': estado,
      },
    );
  }

  // ============================================================
  // ASIGNACIONES
  // ============================================================

  /// Marca un cliente como entregado
  Future<void> marcarClienteEntregado({
    required int domiciliarioId,
    required int clienteId,
  }) async {
    await conectar();

    await _connection!.execute(
      Sql.named('''
        UPDATE domicilios.asignaciones 
        SET estado = 'entregado', entregado_at = NOW() 
        WHERE domiciliario_id = @domId AND cliente_id = @clienteId
      '''),
      parameters: {'domId': domiciliarioId, 'clienteId': clienteId},
    );

    // Verificar si quedan asignaciones pendientes
    final pendientes = await _connection!.execute(
      Sql.named('''
        SELECT COUNT(*) FROM domicilios.asignaciones 
        WHERE domiciliario_id = @domId AND estado = 'pendiente'
      '''),
      parameters: {'domId': domiciliarioId},
    );

    if ((pendientes.first[0] as int) == 0) {
      // Si no quedan pendientes, liberar al domiciliario
      await _connection!.execute(
        Sql.named(
          "UPDATE domicilios.domiciliarios SET estado = 'disponible' WHERE id_domiciliario = @id",
        ),
        parameters: {'id': domiciliarioId},
      );
    }
  }

  /// Guarda una ubicación del domiciliario para tracking
  Future<void> guardarUbicacionTrackingInt({
    required int domiciliarioId,
    required double latitud,
    required double longitud,
  }) async {
    await conectar();

    await _connection!.execute(
      Sql.named('''
        INSERT INTO domicilios.ubicaciones_tracking (domiciliario_id, latitud, longitud) 
        VALUES (@domId, @lat, @lng)
      '''),
      parameters: {'domId': domiciliarioId, 'lat': latitud, 'lng': longitud},
    );
  }

  /// Obtiene las últimas ubicaciones de un domiciliario (últimas 24 horas) - versión int
  Future<List<Map<String, dynamic>>> obtenerHistorialUbicacionesInt(
    int domiciliarioId,
  ) async {
    await conectar();

    final result = await _connection!.execute(
      Sql.named('''
        SELECT latitud, longitud, created_at 
        FROM domicilios.ubicaciones_tracking 
        WHERE domiciliario_id = @domId 
          AND created_at > NOW() - INTERVAL '24 hours'
        ORDER BY created_at DESC
      '''),
      parameters: {'domId': domiciliarioId},
    );

    return result
        .map(
          (row) => {
            'latitud': row[0] as double,
            'longitud': row[1] as double,
            'created_at': row[2] as DateTime,
          },
        )
        .toList();
  }

  /// Limpia las ubicaciones antiguas (más de 24 horas)
  Future<void> limpiarUbicacionesAntiguas() async {
    await conectar();

    await _connection!.execute(
      "DELETE FROM domicilios.ubicaciones_tracking WHERE created_at < NOW() - INTERVAL '24 hours'",
    );
  }

  /// Obtiene la última ubicación de un domiciliario
  Future<Map<String, double>?> obtenerUltimaUbicacion(
    int domiciliarioId,
  ) async {
    await conectar();

    final result = await _connection!.execute(
      Sql.named('''
        SELECT latitud, longitud FROM domicilios.domiciliarios WHERE id_domiciliario = @id
      '''),
      parameters: {'id': domiciliarioId},
    );

    if (result.isEmpty) return null;

    final row = result.first;
    final lat = row[0];
    final lng = row[1];

    if (lat == null || lng == null) return null;

    return {
      'latitud': (lat as num).toDouble(),
      'longitud': (lng as num).toDouble(),
    };
  }

  // ============================================================
  // MÉTODOS CON STRING ID (para compatibilidad con DataService)
  // ============================================================

  /// Actualiza ubicación usando String ID
  Future<void> actualizarUbicacion(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    await actualizarUbicacionDomiciliario(
      domiciliarioId: int.parse(domiciliarioId),
      latitud: latitud,
      longitud: longitud,
    );
  }

  /// Actualiza el estado de un domiciliario
  Future<void> actualizarEstadoDomiciliario(
    String domiciliarioId,
    String estado,
  ) async {
    await conectar();
    await _connection!.execute(
      Sql.named(
        "UPDATE domicilios.domiciliarios SET estado = @estado WHERE id_domiciliario = @id",
      ),
      parameters: {'id': int.parse(domiciliarioId), 'estado': estado},
    );
  }

  /// Obtiene domiciliario por ID (String)
  Future<Domiciliario?> obtenerDomiciliarioPorId(String id) async {
    final intId = int.tryParse(id);
    if (intId == null) return null;

    await conectar();

    final result = await _connection!.execute(
      Sql.named(
        'SELECT id_domiciliario, documento, nombre, telefono, estado, latitud, longitud FROM domicilios.domiciliarios WHERE id_domiciliario = @id',
      ),
      parameters: {'id': intId},
    );

    if (result.isEmpty) return null;

    final row = result.first;

    // Obtener clientes asignados
    final asignaciones = await _connection!.execute(
      Sql.named('''
        SELECT c.id_cliente FROM domicilios.asignaciones a 
        JOIN domicilios.clientes c ON a.cliente_id = c.id_cliente 
        WHERE a.domiciliario_id = @domId AND a.estado = 'pendiente'
        ORDER BY a.orden
      '''),
      parameters: {'domId': intId},
    );

    return Domiciliario(
      id: row[0].toString(),
      nombre: row[2] as String?,
      latitud: (row[5] as num?)?.toDouble() ?? 0.0,
      longitud: (row[6] as num?)?.toDouble() ?? 0.0,
      estado: row[4] as String? ?? 'disponible',
      clientesAsignados: asignaciones.map((r) => r[0].toString()).toList(),
    );
  }

  /// Obtiene clientes pendientes (sin asignar o sin domiciliario)
  Future<List<Cliente>> obtenerClientesPendientes() async {
    await conectar();

    final result = await _connection!.execute('''
      SELECT c.id_cliente, c.documento, c.nombre, c.direccion, c.telefono, c.latitud, c.longitud
      FROM domicilios.clientes c
      LEFT JOIN domicilios.asignaciones a ON c.id_cliente = a.cliente_id AND a.estado = 'pendiente'
      WHERE a.id_asignacion IS NULL
      ORDER BY c.nombre
    ''');

    return result.map((row) {
      return Cliente(
        id: row[0].toString(),
        documento: row[1] as String? ?? '',
        nombre: row[2] as String? ?? '',
        direccion: row[3] as String? ?? '',
        telefono: row[4] as String? ?? '',
        latitud: (row[5] as num?)?.toDouble(),
        longitud: (row[6] as num?)?.toDouble(),
      );
    }).toList();
  }

  /// Obtiene cliente por ID (String)
  Future<Cliente?> obtenerClientePorId(String id) async {
    final intId = int.tryParse(id);
    if (intId == null) return null;

    await conectar();

    final result = await _connection!.execute(
      Sql.named(
        'SELECT id_cliente, documento, nombre, direccion, telefono, latitud, longitud FROM domicilios.clientes WHERE id_cliente = @id',
      ),
      parameters: {'id': intId},
    );

    if (result.isEmpty) return null;

    final row = result.first;
    return Cliente(
      id: row[0].toString(),
      documento: row[1] as String? ?? '',
      nombre: row[2] as String? ?? '',
      direccion: row[3] as String? ?? '',
      telefono: row[4] as String? ?? '',
      latitud: (row[5] as num?)?.toDouble(),
      longitud: (row[6] as num?)?.toDouble(),
    );
  }

  /// Crea un nuevo cliente
  Future<Cliente> crearCliente(Cliente cliente) async {
    await conectar();

    final result = await _connection!.execute(
      Sql.named('''
        INSERT INTO domicilios.clientes (documento, nombre, direccion, telefono, latitud, longitud)
        VALUES (@documento, @nombre, @direccion, @telefono, @latitud, @longitud)
        RETURNING id_cliente
      '''),
      parameters: {
        'documento': cliente.documento,
        'nombre': cliente.nombre,
        'direccion': cliente.direccion,
        'telefono': cliente.telefono,
        'latitud': cliente.latitud,
        'longitud': cliente.longitud,
      },
    );

    final newId = result.first[0] as int;
    return Cliente(
      id: newId.toString(),
      documento: cliente.documento,
      nombre: cliente.nombre,
      direccion: cliente.direccion,
      telefono: cliente.telefono,
      latitud: cliente.latitud,
      longitud: cliente.longitud,
    );
  }

  /// Actualiza un cliente existente
  Future<Cliente> actualizarCliente(Cliente cliente) async {
    await conectar();

    await _connection!.execute(
      Sql.named('''
        UPDATE domicilios.clientes 
        SET documento = @documento, nombre = @nombre, direccion = @direccion, 
            telefono = @telefono, latitud = @latitud, longitud = @longitud
        WHERE id_cliente = @id
      '''),
      parameters: {
        'id': int.parse(cliente.id),
        'documento': cliente.documento,
        'nombre': cliente.nombre,
        'direccion': cliente.direccion,
        'telefono': cliente.telefono,
        'latitud': cliente.latitud,
        'longitud': cliente.longitud,
      },
    );

    return cliente;
  }

  /// Elimina un cliente
  Future<void> eliminarCliente(String id) async {
    await conectar();

    await _connection!.execute(
      Sql.named('DELETE FROM domicilios.clientes WHERE id_cliente = @id'),
      parameters: {'id': int.parse(id)},
    );
  }

  /// Asigna un cliente a un domiciliario (String IDs)
  Future<void> asignarClienteADomiciliario(
    String domiciliarioId,
    String clienteId,
  ) async {
    await asignarClienteADomiciliarioInt(
      domiciliarioId: int.parse(domiciliarioId),
      clienteId: int.parse(clienteId),
    );
  }

  /// Asigna un cliente a un domiciliario (int)
  Future<void> asignarClienteADomiciliarioInt({
    required int domiciliarioId,
    required int clienteId,
  }) async {
    await conectar();

    // Obtener el siguiente orden
    final ordenResult = await _connection!.execute(
      Sql.named('''
        SELECT COALESCE(MAX(orden), 0) + 1 
        FROM domicilios.asignaciones 
        WHERE domiciliario_id = @domId AND estado = 'pendiente'
      '''),
      parameters: {'domId': domiciliarioId},
    );

    final orden = ordenResult.first[0] as int;

    // Insertar asignación
    await _connection!.execute(
      Sql.named('''
        INSERT INTO domicilios.asignaciones (domiciliario_id, cliente_id, orden, estado) 
        VALUES (@domId, @clienteId, @orden, 'pendiente')
      '''),
      parameters: {
        'domId': domiciliarioId,
        'clienteId': clienteId,
        'orden': orden,
      },
    );

    // Actualizar estado del domiciliario
    await _connection!.execute(
      Sql.named(
        "UPDATE domicilios.domiciliarios SET estado = 'en_ruta' WHERE id_domiciliario = @id",
      ),
      parameters: {'id': domiciliarioId},
    );
  }

  /// Marca un cliente como entregado (String IDs)
  Future<void> marcarClienteComoEntregado(
    String domiciliarioId,
    String clienteId,
  ) async {
    await marcarClienteEntregado(
      domiciliarioId: int.parse(domiciliarioId),
      clienteId: int.parse(clienteId),
    );
  }

  /// Despacha a un domiciliario
  Future<void> despacharDomiciliario(String domiciliarioId) async {
    await conectar();
    await _connection!.execute(
      Sql.named(
        "UPDATE domicilios.domiciliarios SET estado = 'despachado' WHERE id_domiciliario = @id",
      ),
      parameters: {'id': int.parse(domiciliarioId)},
    );
  }

  /// Obtiene clientes asignados (String ID)
  Future<List<Cliente>> obtenerClientesAsignados(String domiciliarioId) async {
    await conectar();

    final result = await _connection!.execute(
      Sql.named('''
        SELECT c.id_cliente, c.documento, c.nombre, c.direccion, c.telefono, c.latitud, c.longitud
        FROM domicilios.asignaciones a
        JOIN domicilios.clientes c ON a.cliente_id = c.id_cliente
        WHERE a.domiciliario_id = @domId AND a.estado = 'pendiente'
        ORDER BY a.orden
      '''),
      parameters: {'domId': int.parse(domiciliarioId)},
    );

    return result.map((row) {
      return Cliente(
        id: row[0].toString(),
        documento: row[1] as String? ?? '',
        nombre: row[2] as String? ?? '',
        direccion: row[3] as String? ?? '',
        telefono: row[4] as String? ?? '',
        latitud: (row[5] as num?)?.toDouble(),
        longitud: (row[6] as num?)?.toDouble(),
      );
    }).toList();
  }

  /// Guarda ubicación de tracking (String ID)
  Future<void> guardarUbicacionTracking(
    String domiciliarioId,
    double latitud,
    double longitud,
  ) async {
    await conectar();

    await _connection!.execute(
      Sql.named('''
        INSERT INTO domicilios.ubicaciones_tracking (domiciliario_id, latitud, longitud) 
        VALUES (@domId, @lat, @lng)
      '''),
      parameters: {
        'domId': int.parse(domiciliarioId),
        'lat': latitud,
        'lng': longitud,
      },
    );
  }

  /// Obtiene historial de ubicaciones (String ID con límite)
  Future<List<Map<String, dynamic>>> obtenerHistorialUbicaciones(
    String domiciliarioId, {
    int limite = 100,
  }) async {
    await conectar();

    final result = await _connection!.execute(
      Sql.named('''
        SELECT latitud, longitud, created_at 
        FROM domicilios.ubicaciones_tracking 
        WHERE domiciliario_id = @domId 
          AND created_at > NOW() - INTERVAL '24 hours'
        ORDER BY created_at DESC
        LIMIT @limite
      '''),
      parameters: {'domId': int.parse(domiciliarioId), 'limite': limite},
    );

    return result
        .map(
          (row) => {
            'latitud': row[0] as double,
            'longitud': row[1] as double,
            'createdAt': (row[2] as DateTime).toIso8601String(),
          },
        )
        .toList();
  }
}
