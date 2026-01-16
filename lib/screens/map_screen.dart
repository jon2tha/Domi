import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../models/cliente.dart';
import '../models/domiciliario.dart';
import '../services/data_service.dart';
import '../services/location_service.dart';
import '../services/directions_service.dart';
import '../services/clientes_service.dart';

/// Pantalla móvil para el domiciliario
/// Muestra el mapa con su ubicación y los clientes asignados para entregar
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Servicios
  final DataService _dataService = DataService();
  final LocationService _locationService = LocationService();
  final DirectionsService _directionsService = DirectionsService();
  final ClientesService _clientesService = ClientesService();

  // Controlador del mapa
  GoogleMapController? _mapController;

  // Estado
  Position? _currentPosition;
  Domiciliario? _miDomiciliario;
  List<Cliente> _clientesAsignados = [];
  Cliente? _clienteEnfocado;
  Set<Marker> _markers = {};
  Set<Polyline> _polylines = {};
  double? _eta;
  double? _distanciaKm;
  bool _cargando = true;
  String? _domiciliarioId;

  // Subscripción a ubicación
  StreamSubscription<Position>? _positionSubscription;

  // Timer para polling de datos (reemplaza Firebase realtime)
  Timer? _pollingTimer;

  // Centro inicial del mapa (Tuluá, Valle del Cauca)
  static const LatLng _tuluaCenter = LatLng(4.0857, -76.1989);

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  /// Inicializa la aplicación
  Future<void> _inicializar() async {
    await _obtenerMiDomiciliario();
    await _inicializarUbicacion();
    _escucharCambiosUbicacion();

    // Limpiar ubicaciones antiguas (más de 24 horas)
    await _dataService.limpiarUbicacionesAntiguas();

    // Polling cada 3 segundos para actualizar datos desde PostgreSQL
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _actualizarDatosDomiciliario();
    });
  }

  /// Obtiene el domiciliario actual (usa el primero de la BD)
  Future<void> _obtenerMiDomiciliario() async {
    try {
      print(' Buscando domiciliarios en PostgreSQL...');
      final domiciliarios = await _dataService.obtenerDomiciliarios();
      print(' Domiciliarios encontrados: ${domiciliarios.length}');

      if (domiciliarios.isNotEmpty) {
        _domiciliarioId = domiciliarios.first.id;
        _miDomiciliario = domiciliarios.first;
        print(
          ' Domiciliario seleccionado: ID=$_domiciliarioId, Nombre=${_miDomiciliario?.nombre}',
        );
        await _cargarClientesAsignados(_miDomiciliario!.clientesAsignados);
        setState(() => _cargando = false);
      } else {
        print(' No hay domiciliarios en la BD');
        setState(() => _cargando = false);
      }
    } catch (e) {
      print(' Error obteniendo domiciliario: $e');
      setState(() => _cargando = false);
    }
  }

  /// Actualiza datos del domiciliario desde PostgreSQL (polling)
  Future<void> _actualizarDatosDomiciliario() async {
    if (_domiciliarioId == null) return;

    try {
      final domiciliarios = await _dataService.obtenerDomiciliarios();
      final domiciliario = domiciliarios.firstWhere(
        (d) => d.id == _domiciliarioId,
        orElse: () => _miDomiciliario!,
      );

      final clientesAnteriores = _miDomiciliario?.clientesAsignados ?? [];
      final clientesNuevos = domiciliario.clientesAsignados;

      // Si cambiaron los clientes asignados, recargar
      if (_listasDiferentes(clientesAnteriores, clientesNuevos)) {
        await _cargarClientesAsignados(clientesNuevos);
      }

      setState(() {
        _miDomiciliario = domiciliario;
      });
    } catch (e) {
      print('Error actualizando datos: $e');
    }
  }

  /// Compara dos listas de strings
  bool _listasDiferentes(List<String> lista1, List<String> lista2) {
    if (lista1.length != lista2.length) return true;
    for (int i = 0; i < lista1.length; i++) {
      if (lista1[i] != lista2[i]) return true;
    }
    return false;
  }

  /// Carga los datos de los clientes asignados desde PostgreSQL
  Future<void> _cargarClientesAsignados(List<String> clienteIds) async {
    if (clienteIds.isEmpty) {
      setState(() {
        _clientesAsignados = [];
        _clienteEnfocado = null;
        _polylines.clear();
        _eta = null;
        _distanciaKm = null;
      });
      _actualizarMarcadores();
      return;
    }

    List<Cliente> clientes = [];

    for (String clienteId in clienteIds) {
      try {
        // Cargar cliente desde PostgreSQL
        final todosClientes = await _dataService.obtenerClientes();
        final cliente = todosClientes.firstWhere(
          (c) => c.id == clienteId,
          orElse: () => Cliente(
            id: clienteId,
            documento: '',
            nombre: 'Cliente $clienteId',
            direccion: 'Sin dirección',
            telefono: '',
          ),
        );

        // Geocodificar si no tiene coordenadas
        if (!cliente.tieneCoordenadas()) {
          final clienteGeocoded = await _clientesService.geocodificarCliente(
            cliente,
          );
          clientes.add(clienteGeocoded);

          // Guardar coordenadas en BD
          if (clienteGeocoded.tieneCoordenadas()) {
            await _dataService.actualizarCliente(clienteGeocoded);
          }
        } else {
          clientes.add(cliente);
        }
      } catch (e) {
        print('Error cargando cliente $clienteId: $e');
      }
    }

    setState(() {
      _clientesAsignados = clientes;
      // Si hay clientes y ninguno enfocado, enfocar el primero
      if (clientes.isNotEmpty && _clienteEnfocado == null) {
        _clienteEnfocado = clientes.first;
      }
    });

    _actualizarMarcadores();
    if (_clienteEnfocado != null) {
      _calcularETA();
      await _dibujarRuta();
    }
  }

  /// Inicializa la ubicación actual
  Future<void> _inicializarUbicacion() async {
    final hasPermission = await _locationService.verificarPermisos();
    if (!hasPermission) {
      _mostrarError('Permisos de ubicación requeridos');
      return;
    }

    final position = await _locationService.obtenerUbicacionActual();
    if (position != null) {
      setState(() => _currentPosition = position);
      _actualizarMarcadores();
      _moverCamara(_locationService.positionToLatLng(position));
      _actualizarMiUbicacionEnPostgres();
    }
  }

  /// Escucha los cambios de ubicación del dispositivo en tiempo real
  void _escucharCambiosUbicacion() {
    _positionSubscription = _locationService
        .escucharUbicacion(distanceFilter: 5)
        .listen((Position position) {
          setState(() => _currentPosition = position);
          _actualizarMarcadores();
          _calcularETA();
          _actualizarMiUbicacionEnPostgres();

          if (_clienteEnfocado != null) {
            _dibujarRuta();
          }
        });
  }

  /// Actualiza la ubicación del domiciliario en PostgreSQL
  Future<void> _actualizarMiUbicacionEnPostgres() async {
    if (_domiciliarioId == null || _currentPosition == null) {
      print(' No se puede guardar ubicación: domiciliarioId=$_domiciliarioId');
      return;
    }

    try {
      print(
        ' Guardando ubicación: lat=${_currentPosition!.latitude.toStringAsFixed(6)}, lng=${_currentPosition!.longitude.toStringAsFixed(6)}',
      );

      // Actualizar ubicación actual del domiciliario
      await _dataService.actualizarUbicacionDomiciliario(
        _domiciliarioId!,
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      // Guardar tracking de ubicación (historial)
      await _dataService.guardarUbicacionTracking(
        _domiciliarioId!,
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      print('Ubicación guardada en BD');
    } catch (e) {
      print(' Error actualizando ubicación: $e');
    }
  }

  /// Actualiza los marcadores en el mapa
  void _actualizarMarcadores() {
    Set<Marker> markers = {};

    // Marcador de mi ubicación
    if (_currentPosition != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('mi_ubicacion'),
          position: LatLng(
            _currentPosition!.latitude,
            _currentPosition!.longitude,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: const InfoWindow(title: 'Mi ubicación'),
        ),
      );
    }

    // Marcadores de clientes asignados
    for (int i = 0; i < _clientesAsignados.length; i++) {
      final cliente = _clientesAsignados[i];
      if (cliente.tieneCoordenadas()) {
        final esEnfocado = _clienteEnfocado?.id == cliente.id;
        markers.add(
          Marker(
            markerId: MarkerId('cliente_${cliente.id}'),
            position: LatLng(cliente.latitud!, cliente.longitud!),
            icon: BitmapDescriptor.defaultMarkerWithHue(
              BitmapDescriptor.hueRed,
            ),
            infoWindow: InfoWindow(
              title: '${i + 1}. ${cliente.nombre}',
              snippet: cliente.direccion,
            ),
            onTap: () => _enfocarCliente(cliente),
          ),
        );
      }
    }

    setState(() => _markers = markers);
  }

  /// Enfoca un cliente específico
  void _enfocarCliente(Cliente cliente) {
    setState(() => _clienteEnfocado = cliente);

    if (cliente.tieneCoordenadas()) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(cliente.latitud!, cliente.longitud!),
          16,
        ),
      );
    }

    _calcularETA();
    _dibujarRuta();
    _actualizarMarcadores();
  }

  /// Calcula el ETA y la distancia
  void _calcularETA() {
    if (_currentPosition != null &&
        _clienteEnfocado != null &&
        _clienteEnfocado!.tieneCoordenadas()) {
      final distanciaMetros = _locationService.calcularDistancia(
        lat1: _currentPosition!.latitude,
        lng1: _currentPosition!.longitude,
        lat2: _clienteEnfocado!.latitud!,
        lng2: _clienteEnfocado!.longitud!,
      );

      final eta = _locationService.calcularETA(
        origenLat: _currentPosition!.latitude,
        origenLng: _currentPosition!.longitude,
        destinoLat: _clienteEnfocado!.latitud!,
        destinoLng: _clienteEnfocado!.longitud!,
      );

      setState(() {
        _eta = eta;
        _distanciaKm = distanciaMetros / 1000;
      });
    } else {
      setState(() {
        _eta = null;
        _distanciaKm = null;
      });
    }
  }

  /// Dibuja la ruta hasta el cliente enfocado
  Future<void> _dibujarRuta() async {
    if (_currentPosition == null ||
        _clienteEnfocado == null ||
        !_clienteEnfocado!.tieneCoordenadas()) {
      setState(() => _polylines.clear());
      return;
    }

    final origen = LatLng(
      _currentPosition!.latitude,
      _currentPosition!.longitude,
    );
    final destino = LatLng(
      _clienteEnfocado!.latitud!,
      _clienteEnfocado!.longitud!,
    );

    final puntosRuta = await _directionsService.obtenerRuta(
      origen: origen,
      destino: destino,
    );

    final polyline = Polyline(
      polylineId: const PolylineId('ruta'),
      points: puntosRuta,
      color: Colors.blue,
      width: 5,
      patterns: [PatternItem.dash(20), PatternItem.gap(10)],
    );

    setState(() => _polylines = {polyline});

    // Ajustar cámara para ver la ruta completa
    _ajustarCamaraParaRuta(origen, destino);
  }

  /// Ajusta la cámara para mostrar toda la ruta
  void _ajustarCamaraParaRuta(LatLng origen, LatLng destino) {
    final bounds = _locationService.calcularBounds(origen, destino);
    _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
  }

  /// Mueve la cámara del mapa a una posición
  void _moverCamara(LatLng position) {
    _mapController?.animateCamera(CameraUpdate.newLatLngZoom(position, 15));
  }

  /// Marca un cliente como entregado
  Future<void> _marcarEntregado(Cliente cliente) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar entrega'),
        content: Text('Has entregado el pedido a ${cliente.nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Si, entregado'),
          ),
        ],
      ),
    );

    if (confirmar != true || _domiciliarioId == null) return;

    try {
      await _dataService.marcarEntregado(_domiciliarioId!, cliente.id);

      _mostrarMensaje('se entregó correctamente: ${cliente.nombre}');

      // Recargar datos
      await _actualizarDatosDomiciliario();

      // Si era el cliente enfocado, enfocar el siguiente
      if (_clienteEnfocado?.id == cliente.id) {
        setState(() => _clienteEnfocado = null);
        if (_clientesAsignados.isNotEmpty) {
          _clienteEnfocado = _clientesAsignados.first;
        }
      }
    } catch (e) {
      _mostrarError('Error al marcar entrega: $e');
    }
  }

  /// Muestra un mensaje de error
  void _mostrarError(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  /// Muestra un mensaje informativo
  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.green),
    );
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _pollingTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _miDomiciliario?.nombre ?? ' Ruta',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.my_location),
            onPressed: () {
              if (_currentPosition != null) {
                _moverCamara(
                  _locationService.positionToLatLng(_currentPosition!),
                );
              }
            },
            tooltip: 'Mi ubicación',
          ),
        ],
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // Mapa
                GoogleMap(
                  initialCameraPosition: const CameraPosition(
                    target: _tuluaCenter,
                    zoom: 14,
                  ),
                  onMapCreated: (controller) => _mapController = controller,
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  mapType: MapType.normal,
                ),

                // Lista de clientes asignados (panel inferior)
                if (_clientesAsignados.isNotEmpty)
                  DraggableScrollableSheet(
                    initialChildSize: 0.35,
                    minChildSize: 0.15,
                    maxChildSize: 0.7,
                    builder: (context, scrollController) {
                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(20),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 10,
                              offset: const Offset(0, -5),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            // Handle para arrastrar
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 12),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey[300],
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            // Título
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              child: Row(
                                children: [
                                  const SizedBox(width: 8),
                                  Text(
                                    'Entregas Pendientes (${_clientesAsignados.length})',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Divider(),
                            // Lista de clientes
                            Expanded(
                              child: ListView.builder(
                                controller: scrollController,
                                itemCount: _clientesAsignados.length,
                                itemBuilder: (context, index) {
                                  final cliente = _clientesAsignados[index];
                                  final esEnfocado =
                                      _clienteEnfocado?.id == cliente.id;
                                  final esPrimero = index == 0;

                                  return Card(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    color: esEnfocado ? Colors.blue[50] : null,
                                    child: ListTile(
                                      leading: CircleAvatar(
                                        backgroundColor: esPrimero
                                            ? Colors.green
                                            : Colors.grey[400],
                                        child: Text(
                                          '${index + 1}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        cliente.nombre,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            cliente.direccion,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          Text(
                                            cliente.telefono,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ],
                                      ),
                                      trailing: esPrimero
                                          ? IconButton(
                                              icon: const Icon(
                                                Icons.check_circle,
                                                color: Colors.green,
                                                size: 32,
                                              ),
                                              onPressed: () =>
                                                  _marcarEntregado(cliente),
                                              tooltip: 'Marcar entregado',
                                            )
                                          : Icon(
                                              Icons.lock,
                                              color: Colors.grey[400],
                                              size: 24,
                                            ),
                                      onTap: () => _enfocarCliente(cliente),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                // Card de ETA cuando hay cliente enfocado
                if (_clienteEnfocado != null && _eta != null)
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Card(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _clienteEnfocado!.nombre,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    _clienteEnfocado!.direccion,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey[600],
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              children: [
                                Text(
                                  '${_eta!.toStringAsFixed(0)} min',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.green,
                                  ),
                                ),
                                if (_distanciaKm != null)
                                  Text(
                                    '${_distanciaKm!.toStringAsFixed(1)} km',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Mensaje cuando no hay entregas
                if (_clientesAsignados.isEmpty && !_cargando)
                  Positioned(
                    bottom: 16,
                    left: 16,
                    right: 16,
                    child: Card(
                      elevation: 8,
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.check_circle,
                              size: 48,
                              color: Colors.green[300],
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Sin entregas pendientes',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _miDomiciliario?.estado == 'disponible'
                                  ? 'Esperando asignación desde el sistema web'
                                  : 'Todas las entregas completadas',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton:
          _clienteEnfocado != null &&
              _clientesAsignados.isNotEmpty &&
              _clienteEnfocado!.id == _clientesAsignados.first.id
          ? FloatingActionButton.extended(
              onPressed: () => _marcarEntregado(_clienteEnfocado!),
              backgroundColor: Colors.green,
              icon: const Icon(Icons.check),
              label: const Text('Entregado'),
            )
          : null,
    );
  }
}
