import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'dart:math' as math;

/// Servicio para manejar la geolocalización y cálculos de distancia
class LocationService {
  // API Key de Google Maps (la misma que está en index.html)
  static const String _googleApiKey = 'AIzaSyBGFPEhi_twyCL_xW2wtj8esJoo5FkcpWc';

  /// Verifica si los permisos de ubicación están concedidos
  Future<bool> verificarPermisos() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Verificar si el servicio de ubicación está habilitado
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    // Verificar permisos
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  /// Obtiene la ubicación actual del dispositivo
  Future<Position?> obtenerUbicacionActual() async {
    try {
      final hasPermission = await verificarPermisos();
      if (!hasPermission) {
        throw Exception('Permisos de ubicación no concedidos');
      }

      return await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
    } catch (e) {
      print('Error obteniendo ubicación: $e');
      return null;
    }
  }

// / Escucha cambios en la ubicacion  del dispositivo 
  Stream<Position> escucharUbicacion({int distanceFilter = 5}) {
    const LocationSettings locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );

    return Geolocator.getPositionStream(locationSettings: locationSettings);
  }

  /// Calcula la distancia entre dos puntos en metros
  /// Usa la fórmula de Haversine
  double calcularDistancia({
    required double lat1,
    required double lng1,
    required double lat2,
    required double lng2,
  }) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  double calcularETA({
    required double origenLat,
    required double origenLng,
    required double destinoLat,
    required double destinoLng,
    double velocidadPromedio = 30.0,
  }) {
    // Calcular distancia en metros
    double distanciaMetros = calcularDistancia(
      lat1: origenLat,
      lng1: origenLng,
      lat2: destinoLat,
      lng2: destinoLng,
    );

    // Convertir a kilómetros
    double distanciaKm = distanciaMetros / 1000; // convierte metros a km

  
    double tiempoHoras = distanciaKm / velocidadPromedio;

    // Convertir a minutos
    double tiempoMinutos = tiempoHoras * 60;

    return tiempoMinutos;
  }


  /// [minutos] - Tiempo en minutos
  String formatearETA(double minutos) {
    if (minutos < 1) {
      return 'Menos de 1 min';
    } else if (minutos < 60) {
      return '${minutos.round()} min';
    } else {
      int horas = (minutos / 60).floor();
      int mins = (minutos % 60).round();
      return '$horas h ${mins > 0 ? '$mins min' : ''}';
    }
  }

  /// Calcula los límites (bounds) para el mapa que incluya dos puntos
  LatLngBounds calcularBounds(LatLng punto1, LatLng punto2) {
    double minLat = math.min(punto1.latitude, punto2.latitude);
    double maxLat = math.max(punto1.latitude, punto2.latitude);
    double minLng = math.min(punto1.longitude, punto2.longitude);
    double maxLng = math.max(punto1.longitude, punto2.longitude);

    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }

  /// Convierte Position a LatLng para Google Maps
  LatLng positionToLatLng(Position position) {
    return LatLng(position.latitude, position.longitude);
  }

  /// Convierte una dirección en coordenadas geográficas (geocodificación)
  /// [direccion] - Dirección completa a convertir
  /// Retorna un LatLng con las coordenadas o null si no se encuentra
  Future<LatLng?> obtenerCoordenadasDeDireccion(String direccion) async {
    try {
      if (kIsWeb) {
        // En Web usamos la API de Google Maps Geocoding directamente
        return await _geocodificarConGoogleAPI(direccion);
      } else {
        // En móvil usamos el paquete geocoding nativo
        List<Location> locations = await locationFromAddress(direccion);
        if (locations.isNotEmpty) {
          return LatLng(locations.first.latitude, locations.first.longitude);
        }
        return null;
      }
    } catch (e) {
      print('Error en geocodificación: $e');
      return null;
    }
  }

  /// Geocodifica usando la API REST de Google Maps (para Web)
  Future<LatLng?> _geocodificarConGoogleAPI(String direccion) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/geocode/json'
        '?address=${Uri.encodeComponent(direccion)}'
        '&key=$_googleApiKey'
        '&region=co', // Colombia
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK' && data['results'].isNotEmpty) {
          final location = data['results'][0]['geometry']['location'];
          return LatLng(location['lat'], location['lng']);
        } else {
          print('Geocoding API status: ${data['status']}');
          return null;
        }
      } else {
        print('Error HTTP en geocodificación: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      print('Error en geocodificación con Google API: $e');
      return null;
    }
  }

  /// Convierte coordenadas geográficas en dirección (geocodificación inversa)
  /// [latitud] - Latitud
  /// [longitud] - Longitud
  /// Retorna la dirección formateada o null si no se encuentra
  Future<String?> obtenerDireccionDeCoordenadas({
    required double latitud,
    required double longitud,
  }) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        latitud,
        longitud,
      );
      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;
        return '${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
      }
      return null;
    } catch (e) {
      print('Error en geocodificación inversa: $e');
      return null;
    }
  }
}
