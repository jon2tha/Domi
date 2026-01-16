import 'package:flutter/material.dart';
import '../models/cliente.dart';
import '../services/clientes_service.dart';

class ClientesListPanel extends StatelessWidget {
  final ClientesService clientesService;
  final Function(Cliente) onClienteSeleccionado;
  final Function(Cliente)? onAsignarDomiciliario;

  const ClientesListPanel({
    super.key,
    required this.clientesService,
    required this.onClienteSeleccionado,
    this.onAsignarDomiciliario,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                const SizedBox(width: 8),
                Text(
                  'Clientes Pendientes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.green[700],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          // Lista de clientes
          Expanded(
            child: StreamBuilder<List<Cliente>>(
              stream: clientesService.obtenerClientesPendientes(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final clientes = snapshot.data ?? [];

                if (clientes.isEmpty) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(height: 16),
                          Text(
                            'No hay clientes pendientes',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(8),
                  itemCount: clientes.length,
                  separatorBuilder: (context, index) =>
                      const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final cliente = clientes[index];
                    return ClienteTile(
                      cliente: cliente,
                      onTap: () => onClienteSeleccionado(cliente),
                      onAsignar: onAsignarDomiciliario != null
                          ? () => onAsignarDomiciliario!(cliente)
                          : null,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Tile individual para cada cliente
class ClienteTile extends StatelessWidget {
  final Cliente cliente;
  final VoidCallback onTap;
  final VoidCallback? onAsignar;

  const ClienteTile({
    super.key,
    required this.cliente,
    required this.onTap,
    this.onAsignar,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Nombre y estado
              Row(
                children: [
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cliente.nombre,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'PENDIENTE',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // Dirección
              Row(
                children: [
                  Text('Dirección:'),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      cliente.direccion,
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              // Teléfono y documento
              Row(
                children: [
                  Text('Teléfono:'),
                  const SizedBox(width: 5),
                  Text(
                    cliente.telefono,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  const SizedBox(width: 16),

                  const SizedBox(width: 8),
                  Text('Documento:'),
                  const SizedBox(width: 5),
                  Text(
                    cliente.documento,
                    style: const TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
