import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'screens/map_screen.dart';
import 'screens/seleccion_domicilios_web_screen.dart';

/// Punto de entrada de la aplicación
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DomiciliosApp());
}

/// Widget principal de la aplicación
class DomiciliosApp extends StatelessWidget {
  const DomiciliosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: kIsWeb ? 'Gestión Domicilios' : 'Seguimiento Domiciliarios',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 2),
      ),
      // Configurar rutas para navegación web
      initialRoute: '/',
      routes: {
        '/': (context) =>
            kIsWeb ? const SeleccionDomiciliosWebScreen() : const MapScreen(),
        '/mapa': (context) => const MapScreen(),
      },
    );
  }
}
