import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../models/domiciliario.dart';
import '../models/cliente.dart';
import '../services/data_service.dart';
import '../services/clientes_service.dart';

/// Pantalla web para asignación de domicilios usando PostgreSQL
/// Muestra 10 direcciones de Tuluá quemadas y permite asignarlas a domiciliarios
class SeleccionDomiciliosWebScreen extends StatefulWidget {
  const SeleccionDomiciliosWebScreen({super.key});

  @override
  State<SeleccionDomiciliosWebScreen> createState() =>
      _SeleccionDomiciliosWebScreenState();
}

class _SeleccionDomiciliosWebScreenState
    extends State<SeleccionDomiciliosWebScreen> {
  // Servicios
  final DataService _dataService = DataService();
  final ClientesService _clientesService = ClientesService();

  // Controlador del mapa
  GoogleMapController? _mapController;

  // Estado
  List<Domiciliario> _domiciliarios = [];
  List<Cliente> _clientes = [];
  Set<Marker> _markers = {};
  bool _cargando = true;
  bool _mapaListo = false;

  // Timer para polling (actualizar cada 3 segundos)

  Timer? _pollingTimer;

  // Centro inicial del mapa (Tuluá, Valle del Cauca)
  static const LatLng _tuluaCenter = LatLng(4.0857, -76.1989);

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  /// Inicializa la pantalla
  Future<void> _inicializar() async {
    await _cargarDatos();
    // Polling cada 3 segundos para actualizar datos
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _cargarDatos();
    });
  }

  /// Carga domiciliarios y clientes desde PostgreSQL
  Future<void> _cargarDatos() async {
    try {
      final domiciliarios = await _dataService.obtenerDomiciliarios();
      final clientes = await _dataService.obtenerClientes();

      // Geocodificar clientes que no tienen coordenadas
      for (int i = 0; i < clientes.length; i++) {
        if (!clientes[i].tieneCoordenadas()) {
          clientes[i] = await _clientesService.geocodificarCliente(clientes[i]);
          // Guardar coordenadas en la BD
          if (clientes[i].tieneCoordenadas()) {
            await _dataService.actualizarCoordenadasCliente(
              clienteId: clientes[i].id,
              latitud: clientes[i].latitud!,
              longitud: clientes[i].longitud!,
            );
          }
        }
      }

      setState(() {
        _domiciliarios = domiciliarios;
        _clientes = clientes;
        _cargando = false;
      });
      _actualizarMarcadores();
    } catch (e) {
      print('Error cargando datos: $e');
      setState(() => _cargando = false);
    }
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  /// Actualiza los marcadores en el mapa
  void _actualizarMarcadores() {
    Set<Marker> markers = {};

    print(' Total clientes: ${_clientes.length}');

    // Marcadores de clientes (solo los NO asignados a ningún domiciliario)
    for (final cliente in _clientes) {
      // Verificar si el cliente está asignado a algún domiciliario
      bool estaAsignado = _domiciliarios.any(
        (d) => d.clientesAsignados.contains(cliente.id),
      );

      print(
        ' Cliente ${cliente.nombre}: asignado=$estaAsignado, coords=${cliente.latitud},${cliente.longitud}',
      );

      if (estaAsignado || !cliente.tieneCoordenadas()) continue;

      markers.add(
        Marker(
          markerId: MarkerId('cliente_${cliente.id}'),
          position: LatLng(cliente.latitud!, cliente.longitud!),
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          infoWindow: InfoWindow(
            title: cliente.nombre,
            snippet: cliente.direccion,
          ),
          onTap: () => _mostrarModalAsignacion(cliente),
        ),
      );
    }

    // Marcadores de domiciliarios
    for (final domiciliario in _domiciliarios) {
      markers.add(
        Marker(
          markerId: MarkerId('domiciliario_${domiciliario.id}'),
          position: LatLng(domiciliario.latitud, domiciliario.longitud),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          infoWindow: InfoWindow(
            title: ' ${domiciliario.nombre ?? domiciliario.id}',
            snippet: domiciliario.estado.toUpperCase(),
          ),
        ),
      );
    }

    setState(() {
      _markers = markers;
    });
  }

  /// Muestra el modal para asignar un domiciliario al cliente
  void _mostrarModalAsignacion(Cliente cliente) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 450,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Encabezado
              Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Asignar Domiciliario',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // Información del cliente
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildInfoRow('Cliente', cliente.nombre),
                    const SizedBox(height: 12),
                    _buildInfoRow('Dirección', cliente.direccion),
                    const SizedBox(height: 12),
                    _buildInfoRow('Teléfono', cliente.telefono),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Título selección de domiciliario
              const Text(
                'Seleccionar Domiciliario:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 12),

              // Lista de domiciliarios
              if (_domiciliarios.isEmpty)
                Container(
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 48,
                        color: Colors.orange[300],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'No hay domiciliarios registrados',
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: _domiciliarios.length,
                    itemBuilder: (context, index) {
                      final domiciliario = _domiciliarios[index];
                      final puedeRecibir = domiciliario.puedeRecibirClientes();
                      final estaDespachado = domiciliario.estaDespachado();
                      final clientesEnRuta =
                          domiciliario.clientesAsignados.length;

                      // Determinar color según estado
                      Color colorFondo;
                      Color colorCirculo;
                      String estadoTexto;

                      if (domiciliario.estado == 'disponible') {
                        colorFondo = Colors.green[50]!;
                        colorCirculo = Colors.green;
                        estadoTexto = 'Disponible';
                      } else {
                        colorFondo = Colors.orange[50]!;
                        ;
                        colorCirculo = Colors.orange;
                        estadoTexto = 'En ruta ($clientesEnRuta entregas)';
                      }

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        color: colorFondo,
                        child: ListTile(
                          title: Text(
                            domiciliario.nombre ?? 'Domiciliario ${index + 1}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            estadoTexto,
                            style: TextStyle(color: colorCirculo),
                          ),
                          trailing: puedeRecibir
                              ? ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                    _asignarDomiciliario(cliente, domiciliario);
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green[700],
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                  ),
                                  child: const Text('Asignar'),
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red[100],
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'No disponible',
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                        ),
                      );
                    },
                  ),
                ),

              const SizedBox(height: 16),

              // Botón cancelar
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Widget para mostrar una fila de información
  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Asigna el cliente a un domiciliario
  Future<void> _asignarDomiciliario(
    Cliente cliente,
    Domiciliario domiciliario,
  ) async {
    try {
      // Asignar en PostgreSQL
      await _dataService.asignarClienteADomiciliario(
        domiciliario.id,
        cliente.id,
      );

      // Recargar datos para reflejar cambios
      await _cargarDatos();
      _actualizarMarcadores();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '${cliente.nombre} asignado a ${domiciliario.nombre}',
                  ),
                ),
              ],
            ),
            backgroundColor: Colors.green[700],
            behavior: SnackBarBehavior.floating,
            margin: const EdgeInsets.all(16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al asignar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [Text(' Domicilios')],
        ),
        backgroundColor: Colors.green[700],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                // Panel lateral de domiciliarios
                Container(
                  width: 350,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Encabezado del panel
                      Container(
                        padding: const EdgeInsets.all(16),
                        color: Colors.grey[100],
                        child: Row(
                          children: [
                            Icon(Icons.people, color: Colors.green[700]),
                            const SizedBox(width: 8),
                            const Text(
                              'Domiciliarios',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Lista de domiciliarios
                      Expanded(
                        child: _domiciliarios.isEmpty
                            ? const Center(
                                child: Text(
                                  'No hay domiciliarios',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.all(8),
                                itemCount: _domiciliarios.length,
                                itemBuilder: (context, index) {
                                  final domiciliario = _domiciliarios[index];
                                  return _buildDomiciliarioCard(domiciliario);
                                },
                              ),
                      ),
                    ],
                  ),
                ),
                // Mapa
                Expanded(
                  child: Stack(
                    children: [
                      // Mapa a pantalla completa
                      GoogleMap(
                        initialCameraPosition: const CameraPosition(
                          target: _tuluaCenter,
                          zoom: 14,
                        ),
                        onMapCreated: (controller) {
                          _mapController = controller;
                          setState(() {
                            _mapaListo = true;
                          });
                        },
                        markers: _markers,
                        mapType: MapType.normal,
                        zoomControlsEnabled: true,
                        mapToolbarEnabled: true,
                      ),

                      // Indicador de carga del mapa
                      if (!_mapaListo)
                        Container(
                          color: Colors.white.withOpacity(0.8),
                          child: const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 16),
                                Text(
                                  'Cargando mapa...',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  /// Construye la tarjeta de un domiciliario en el panel lateral
  Widget _buildDomiciliarioCard(Domiciliario domiciliario) {
    final clientesEnRuta = domiciliario.clientesAsignados.length;

    // Determinar texto y color del estado
    Color colorEstado;
    String estadoTexto;

    if (domiciliario.estado == 'disponible') {
      colorEstado = Colors.green;
      estadoTexto = 'Disponible';
    } else {
      colorEstado = Colors.orange;
      estadoTexto = 'En ruta';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.green, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Nombre y estado
            Text(
              domiciliario.nombre ?? domiciliario.id,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              estadoTexto,
              style: TextStyle(color: colorEstado, fontWeight: FontWeight.w500),
            ),

            // Clientes asignados
            if (clientesEnRuta > 0) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.people, size: 18, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Text(
                      '$clientesEnRuta cliente${clientesEnRuta > 1 ? 's' : ''} asignado${clientesEnRuta > 1 ? 's' : ''}',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Item de la leyenda
  Widget _buildLeyendaItem(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
