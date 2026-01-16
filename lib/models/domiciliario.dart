class Domiciliario {
  final String id;
  final String? nombre;
  final double latitud;
  final double longitud;
  final String estado;
  final List<String> clientesAsignados;
  final DateTime? updatedAt;

  Domiciliario({
    required this.id,
    this.nombre,
    required this.latitud,
    required this.longitud,
    required this.estado,
    this.clientesAsignados = const [],
    this.updatedAt,
  });

  /// Convierte el Domiciliario a un Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'latitud': latitud,
      'longitud': longitud,
      'estado': estado,
      'clientesAsignados': clientesAsignados,
      'updatedAt': updatedAt?.toIso8601String(),
    };
  }

  /// Verifica si tiene clientes asignados
  bool tieneClientesAsignados() {
    return clientesAsignados.isNotEmpty;
  }

  /// Verifica si el domiciliario está despachado
  bool estaDespachado() {
    return estado == 'despachado';
  }

  /// Verifica si puede recibir más clientes (siempre puede, incluso despachado)
  bool puedeRecibirClientes() {
    return estado == 'disponible' ||
        estado == 'en_ruta' ||
        estado == 'despachado';
  }

  /// Copia el domiciliario con nuevos valores opcionales
  Domiciliario copyWith({
    String? id,
    String? nombre,
    double? latitud,
    double? longitud,
    String? estado,
    List<String>? clientesAsignados,
    DateTime? updatedAt,
  }) {
    return Domiciliario(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
      estado: estado ?? this.estado,
      clientesAsignados: clientesAsignados ?? this.clientesAsignados,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
