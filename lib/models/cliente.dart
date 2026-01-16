class Cliente {
  final String id;
  final String nombre;
  final String direccion;
  final String telefono;
  final String documento;

  double? latitud;
  double? longitud;

  Cliente({
    required this.id,
    required this.nombre,
    required this.direccion,
    required this.telefono,
    required this.documento,
    this.latitud,
    this.longitud,
  });

  /// Convierte el Cliente a un Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'direccion': direccion,
      'telefono': telefono,
      'documento': documento,
      'latitud': latitud,
      'longitud': longitud,
    };
  }

  /// Copia el cliente con nuevos valores opcionales
  Cliente copyWith({
    String? id,
    String? nombre,
    String? direccion,
    String? telefono,
    String? documento,
    double? latitud,
    double? longitud,
  }) {
    return Cliente(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      direccion: direccion ?? this.direccion,
      telefono: telefono ?? this.telefono,
      documento: documento ?? this.documento,
      latitud: latitud ?? this.latitud,
      longitud: longitud ?? this.longitud,
    );
  }

  /// Verifica si el cliente tiene coordenadas calculadas
  bool tieneCoordenadas() {
    return latitud != null && longitud != null;
  }
}
