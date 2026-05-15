import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import 'editar_usuario_page.dart';

class UsuariosPage extends StatefulWidget {
  const UsuariosPage({super.key});

  @override
  State<UsuariosPage> createState() => _UsuariosPageState();
}

class _UsuariosPageState extends State<UsuariosPage> {
  String filtro = 'todos';
  String busquedaNombre = '';
  String _ordenamiento = 'Nombre (A-Z)';
  final TextEditingController _busquedaController = TextEditingController();

  static const Color secondaryColor = Color.fromARGB(255, 39, 9, 110);

  void _mostrarDialogoFiltro() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Filtrar por tipo de usuario',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 15),
              ...['todos', 'usuario', 'admin'].map((tipo) {
                return ListTile(
                  title: Text(tipo[0].toUpperCase() + tipo.substring(1)),
                  leading: Radio<String>(
                    value: tipo,
                    groupValue: filtro,
                    onChanged: (value) {
                      setState(() {
                        filtro = value!;
                      });
                      Navigator.pop(context);
                    },
                  ),
                );
              }).toList(),
            ],
          ),
        );
      },
    );
  }

  void _confirmarEliminarUsuario(BuildContext context, String uid) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_forever, color: secondaryColor, size: 48),
              const SizedBox(height: 16),
              const Text(
                '¿Estás seguro que quieres eliminar este usuario?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: secondaryColor,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: secondaryColor,
                      side: const BorderSide(color: secondaryColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('No', style: TextStyle(fontSize: 16)),
                  ),
                  ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(context);
                      await FirebaseFirestore.instance.collection('usuarios').doc(uid).delete();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: secondaryColor,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('Sí', style: TextStyle(fontSize: 16)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Widget _buildTopHeader(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top < 24 ? 45.0 : MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, 20),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF4BA0F0), Color(0xFF27096E)],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0xFF4BA0F0),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Usuarios Existentes',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.filter_list, color: Colors.white),
            tooltip: 'Filtrar usuarios',
            onPressed: _mostrarDialogoFiltro,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FC),
      body: Column(
        children: [
          _buildTopHeader(context),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _busquedaController,
                    onChanged: (value) {
                      setState(() {
                        busquedaNombre = value.toLowerCase();
                      });
                    },
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF27096E)),
                      hintText: 'Buscar por nombre...',
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(30),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    style: const TextStyle(color: Color(0xFF27096E)),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _ordenamiento,
                      icon: const Icon(Icons.sort, color: Color(0xFF4BA0F0)),
                      items: ['Nombre (A-Z)', 'Nombre (Z-A)'].map((o) {
                        return DropdownMenuItem(value: o, child: Text(o, style: const TextStyle(fontSize: 14)));
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) setState(() { _ordenamiento = v; });
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('usuarios').snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final usuariosDocs = snapshot.data!.docs;

                  final filtrados = usuariosDocs.where((doc) {
                    final tipo = doc['tipoUsuario'] ?? 'usuario';
                    final nombre = (doc['nombre'] ?? '').toString().toLowerCase();
                    final coincideFiltro = filtro == 'todos' || tipo == filtro;
                    final coincideBusqueda = nombre.contains(busquedaNombre);
                    return coincideFiltro && coincideBusqueda;
                  }).toList();

                  if (_ordenamiento == 'Nombre (A-Z)') {
                    filtrados.sort((a, b) => (a['nombre']?.toString() ?? '').compareTo(b['nombre']?.toString() ?? ''));
                  } else if (_ordenamiento == 'Nombre (Z-A)') {
                    filtrados.sort((a, b) => (b['nombre']?.toString() ?? '').compareTo(a['nombre']?.toString() ?? ''));
                  }

                  if (filtrados.isEmpty) {
                    return const Center(child: Text('No hay usuarios que coincidan.'));
                  }

                  return ListView.builder(
                    itemCount: filtrados.length,
                    itemBuilder: (context, index) {
                      final doc = filtrados[index];
                      final data = doc.data() as Map<String, dynamic>;

                      return Container(
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.05),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          title: Text(
                            data['nombre'] ?? 'Sin nombre',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF27096E),
                            ),
                          ),
                          subtitle: Text(
                            'Correo: ${data['correo'] ?? '---'}\n'
                            'Teléfono: ${data['telefono'] ?? '---'}\n'
                            'Carrera: ${data['grupo'] ?? '---'}\n'
                            'Folio: ${data['folio'] ?? '---'}\n'
                            'Tipo: ${data['tipoUsuario'] ?? 'usuario'}',
                            style: const TextStyle(
                              color: Colors.black87,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF4BA0F0).withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.edit, color: Color(0xFF4BA0F0)),
                                  onPressed: () {
                                    final user = UserModel(
                                      uid: doc.id,
                                      nombre: data['nombre'] ?? '',
                                      correo: data['correo'] ?? '',
                                      telefono: data['telefono'] ?? '',
                                      grupo: data['grupo'] ?? '',
                                      tipoUsuario: data['tipoUsuario'] ?? 'usuario',
                                    );
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditarUsuarioPage(user: user),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.redAccent.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                                  onPressed: () {
                                    _confirmarEliminarUsuario(context, doc.id);
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
