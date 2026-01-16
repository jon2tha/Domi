import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:flutter_polyline_points/flutter_polyline_points.dart';

/// Servicio para obtener direcciones y rutas usando Google Directions API
class DirectionsService {
  static const String _apiKey = 'AIzaSyBGFPEhi_twyCL_xW2wtj8esJoo5FkcpWc';

  final PolylinePoints _polylinePoints = PolylinePoints();

  /// Obtiene la ruta entre dos puntos usando Google Directions API
  /// [origen] - Punto de inicio
  /// [destino] - Punto de destino
  /// Retorna una lista de LatLng que representa la ruta
  Future<List<LatLng>> obtenerRuta({
    required LatLng origen,
    required LatLng destino,
  }) async {
    try {
      // URL de la API de Google Directions
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origen.latitude},${origen.longitude}'
        '&destination=${destino.latitude},${destino.longitude}'
        '&mode=driving'
        '&key=$_apiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK') {
          final String encodedPolyline =
              data['routes'][0]['overview_polyline']['points'];

          // Decodificar el polyline
          List<PointLatLng> result = _polylinePoints.decodePolyline(
            encodedPolyline,
          );

          // Convertir a lista de LatLng
          return result
              .map((point) => LatLng(point.latitude, point.longitude))
              .toList();
        } else if (data['status'] == 'REQUEST_DENIED') {
          print(' API Key inválida o Directions API no habilitada');
          return _obtenerRutaDirecta(origen, destino);
        }
      }
    } catch (e) {
      print('Error obteniendo ruta: $e');
    }

    // Si hay error, retornar ruta directa
    return _obtenerRutaDirecta(origen, destino);
  }

  /// Obtiene una ruta directa (línea recta) como fallback
  List<LatLng> _obtenerRutaDirecta(LatLng origen, LatLng destino) {
    return [origen, destino];
  }

  /// Obtiene información detallada de la ruta incluyendo distancia y duración
  Future<Map<String, dynamic>?> obtenerInformacionRuta({
    required LatLng origen,
    required LatLng destino,
  }) async {
    try {
      final url = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json?'
        'origin=${origen.latitude},${origen.longitude}'
        '&destination=${destino.latitude},${destino.longitude}'
        '&mode=driving'
        '&key=$_apiKey',
      );

      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (data['status'] == 'OK') {
          final route = data['routes'][0];
          final leg = route['legs'][0];

          return {
            'distancia': leg['distance']['text'],
            'duracion': leg['duration']['text'],
            'distanciaMetros': leg['distance']['value'],
            'duracionSegundos': leg['duration']['value'],
          };
        }
      }
    } catch (e) {
      print('Error obteniendo información de ruta: $e');
    }

    return null;
  }
}
