import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AvisoPrivacidadPage extends StatefulWidget {
  const AvisoPrivacidadPage({super.key});

  @override
  State<AvisoPrivacidadPage> createState() => _AvisoPrivacidadPageState();
}

class _AvisoPrivacidadPageState extends State<AvisoPrivacidadPage> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _textoController = TextEditingController();

  void _mostrarDialogoAviso({DocumentSnapshot? aviso}) {
    if (aviso != null) {
      _tituloController.text = aviso['titulo'] ?? '';
      _textoController.text = aviso['texto'] ?? '';
    } else {
      _tituloController.clear();
      _textoController.clear();
    }

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          title: Text(
            aviso == null ? 'Nuevo Aviso' : 'Editar Aviso',
            style: const TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold),
          ),
          content: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _tituloController,
                    decoration: InputDecoration(
                      labelText: 'Título del Aviso (Ej. Versión 2026)',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FC),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Requerido';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _textoController,
                    maxLines: 8,
                    decoration: InputDecoration(
                      labelText: 'Texto del aviso',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                      filled: true,
                      fillColor: const Color(0xFFF4F7FC),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return 'Requerido';
                      return null;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(color: Colors.redAccent)),
            ),
            ElevatedButton(
              onPressed: () async {
                if (_formKey.currentState!.validate()) {
                  final data = {
                    'titulo': _tituloController.text.trim(),
                    'texto': _textoController.text.trim(),
                    'fechaActualizacion': FieldValue.serverTimestamp(),
                  };

                  try {
                    if (aviso == null) {
                      data['activo'] = false; // Por defecto no activo
                      await FirebaseFirestore.instance.collection('avisos_privacidad').add(data);
                    } else {
                      await FirebaseFirestore.instance.collection('avisos_privacidad').doc(aviso.id).update(data);
                    }
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Aviso guardado exitosamente'), backgroundColor: Colors.green),
                    );
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error al guardar: $e'), backgroundColor: Colors.redAccent),
                    );
                  }
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4BA0F0),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
              child: const Text('Guardar', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  void _eliminarAviso(String id) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text('Confirmar', style: TextStyle(color: Color(0xFF27096E))),
        content: const Text('¿Eliminar este aviso de privacidad?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('avisos_privacidad').doc(id).delete();
              Navigator.pop(context);
            },
            child: const Text('Eliminar', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  void _activarAviso(String idActivar) async {
    try {
      // Obtener todos y desactivar
      final snapshot = await FirebaseFirestore.instance.collection('avisos_privacidad').get();
      WriteBatch batch = FirebaseFirestore.instance.batch();
      
      for (var doc in snapshot.docs) {
        batch.update(doc.reference, {'activo': doc.id == idActivar});
      }
      
      await batch.commit();
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aviso activado correctamente'), backgroundColor: Colors.green),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al activar: $e'), backgroundColor: Colors.redAccent),
      );
    }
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
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const Expanded(
            child: Text(
              'Avisos de Privacidad',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 20),
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add, color: Colors.white),
            onPressed: () => _mostrarDialogoAviso(),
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
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Crea múltiples avisos de privacidad y marca cuál es el que se debe mostrar en la página de registro.',
              style: TextStyle(color: Colors.black54),
              textAlign: TextAlign.justify,
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('avisos_privacidad').orderBy('fechaActualizacion', descending: true).snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('Error de permisos o conexión. Revisa las reglas de Firestore.'));
                }
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                
                final avisos = snapshot.data!.docs;

                if (avisos.isEmpty) {
                  return const Center(child: Text('No hay avisos creados.', style: TextStyle(fontSize: 16, color: Colors.black54)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: avisos.length,
                  itemBuilder: (context, index) {
                    final aviso = avisos[index];
                    final bool activo = aviso['activo'] ?? false;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: activo ? const BorderSide(color: Color(0xFF4BA0F0), width: 2) : BorderSide.none,
                      ),
                      elevation: activo ? 8 : 2,
                      shadowColor: activo ? const Color(0xFF4BA0F0).withOpacity(0.4) : null,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    aviso['titulo'] ?? 'Sin título',
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF27096E), fontSize: 18),
                                  ),
                                ),
                                if (activo)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF4BA0F0).withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Text('ACTIVO', style: TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.bold, fontSize: 12)),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              aviso['texto'] ?? '',
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: Colors.black87),
                            ),
                            const Divider(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Switch(
                                      value: activo,
                                      activeColor: const Color(0xFF4BA0F0),
                                      onChanged: (val) {
                                        if (val) _activarAviso(aviso.id);
                                      },
                                    ),
                                    const Text('Mostrar en app', style: TextStyle(color: Colors.black54, fontSize: 12)),
                                  ],
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit, color: Color(0xFF27096E)),
                                      onPressed: () => _mostrarDialogoAviso(aviso: aviso),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete, color: Colors.redAccent),
                                      onPressed: () => _eliminarAviso(aviso.id),
                                    ),
                                  ],
                                ),
                              ],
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
        ],
      ),
    );
  }
}
