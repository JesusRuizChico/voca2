import os

path = r"c:\Users\Jesus Ruiz\Documents\vocacional2\lib\pages\encuestas_contestadas_page.dart"
with open(path, "r", encoding="utf-8") as f:
    lines = f.readlines()

new_content = []
skip = False
for i, line in enumerate(lines):
    if "String busqueda = '';" in line:
        new_content.append(line)
        new_content.append("  String _filtroGrupo = 'Todos';\n")
        new_content.append("  String _ordenamiento = 'Riesgo (Alto - Bajo)';\n\n")
        new_content.append("  bool _areaAfin(String elegida, List<String> topTres) {\n")
        new_content.append("    if (elegida.isEmpty || topTres.isEmpty) return false;\n")
        new_content.append("    List<List<String>> areas = [\n")
        new_content.append("       ['desarrollo', 'software', 'sistemas', 'computación', 'informática', 'inteligencia', 'artificial', 'datos'],\n")
        new_content.append("       ['mecatrónica', 'automatización', 'robótica', 'electrónica', 'energía', 'turbo', 'solar', 'industrial', 'mecánica', 'mantenimiento'],\n")
        new_content.append("       ['negocios', 'administración', 'contaduría', 'finanzas', 'mercadotecnia', 'comercio'],\n")
        new_content.append("       ['salud', 'enfermería', 'medicina', 'terapia', 'química', 'farmacia'],\n")
        new_content.append("       ['derecho', 'leyes', 'criminalística', 'seguridad', 'abogado'],\n")
        new_content.append("    ];\n")
        new_content.append("    String elegidaLower = elegida.toLowerCase();\n")
        new_content.append("    List<String>? areaElegida;\n")
        new_content.append("    for (var area in areas) {\n")
        new_content.append("      if (area.any((palabra) => elegidaLower.contains(palabra))) {\n")
        new_content.append("        areaElegida = area;\n")
        new_content.append("        break;\n")
        new_content.append("      }\n")
        new_content.append("    }\n")
        new_content.append("    if (areaElegida == null) return false;\n")
        new_content.append("    for (String carreraItem in topTres) {\n")
        new_content.append("      String carreraLower = carreraItem.toLowerCase();\n")
        new_content.append("      if (areaElegida.any((palabra) => carreraLower.contains(palabra))) {\n")
        new_content.append("        return true;\n")
        new_content.append("      }\n")
        new_content.append("    }\n")
        new_content.append("    return false;\n")
        new_content.append("  }\n\n")
        new_content.append("  Future<List<Map<String, dynamic>>> _procesarDatos(List<QueryDocumentSnapshot> respuestas) async {\n")
        new_content.append("    Map<String, List<QueryDocumentSnapshot>> respuestasPorUsuario = {};\n")
        new_content.append("    for (var doc in respuestas) {\n")
        new_content.append("      final data = doc.data() as Map<String, dynamic>;\n")
        new_content.append("      final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();\n")
        new_content.append("      respuestasPorUsuario.putIfAbsent(usuarioId, () => []).add(doc);\n")
        new_content.append("    }\n\n")
        new_content.append("    List<Map<String, dynamic>> listaFinal = [];\n")
        new_content.append("    for (var entry in respuestasPorUsuario.entries) {\n")
        new_content.append("      String uId = entry.key;\n")
        new_content.append("      final respuestasUsuario = entry.value;\n")
        new_content.append("      var userData = await _getDatosUsuario(uId);\n")
        new_content.append("      \n")
        new_content.append("      Map<String, double> acumulador = {};\n")
        new_content.append("      Map<String, List<Map<String, dynamic>>> respuestasPorCarrera = {};\n")
        new_content.append("      \n")
        new_content.append("      for (var doc in respuestasUsuario) {\n")
        new_content.append("        final data = doc.data() as Map<String, dynamic>;\n")
        new_content.append("        final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;\n")
        new_content.append("        if (puntajesPorCarrera != null) {\n")
        new_content.append("          puntajesPorCarrera.forEach((carrera, puntaje) {\n")
        new_content.append("            final valorDouble = (puntaje is num) ? puntaje.toDouble() : 0.0;\n")
        new_content.append("            acumulador[carrera] = (acumulador[carrera] ?? 0) + valorDouble;\n\n")
        new_content.append("            final respCrudas = data[carrera];\n")
        new_content.append("            if (respCrudas != null && respCrudas is List) {\n")
        new_content.append("              respuestasPorCarrera[carrera] = respuestasPorCarrera[carrera] ?? [];\n")
        new_content.append("              respuestasPorCarrera[carrera]!.addAll(List<Map<String, dynamic>>.from(respCrudas));\n")
        new_content.append("            }\n")
        new_content.append("          });\n")
        new_content.append("        }\n")
        new_content.append("      }\n\n")
        new_content.append("      final top3Afinidades = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));\n")
        new_content.append("      final top3 = top3Afinidades.take(3).toList();\n")
        new_content.append("      List<String> userTop3 = top3.map((e) => e.key.trim()).toList();\n\n")
        new_content.append("      String grupoUsuario = userData['grupo']?.toString().trim() ?? '';\n")
        new_content.append("      int rUsuario = 3;\n")
        new_content.append("      if (grupoUsuario.isNotEmpty && userTop3.contains(grupoUsuario)) {\n")
        new_content.append("        rUsuario = 1;\n")
        new_content.append("      } else if (_areaAfin(grupoUsuario, userTop3)) {\n")
        new_content.append("        rUsuario = 2;\n")
        new_content.append("      }\n\n")
        new_content.append("      listaFinal.add({\n")
        new_content.append("        'uId': uId,\n")
        new_content.append("        'nombre': userData['nombre'] ?? 'Desconocido',\n")
        new_content.append("        'grupo': grupoUsuario,\n")
        new_content.append("        'rango': rUsuario,\n")
        new_content.append("        'respuestas': respuestasUsuario,\n")
        new_content.append("        'top3': top3,\n")
        new_content.append("        'acumulador': acumulador,\n")
        new_content.append("        'respuestasPorCarrera': respuestasPorCarrera,\n")
        new_content.append("      });\n")
        new_content.append("    }\n")
        new_content.append("    return listaFinal;\n")
        new_content.append("  }\n\n")
        continue

    # Inner sonAfines replacements
    if "bool sonAfines(String elegida, List<String> topTres) {" in line:
        skip = True
    if skip and "return false;" in line and "}" in lines[i+1] and "if (carreraElegida.isNotEmpty" in lines[i+3]:
        skip = False
        continue
    if skip and "}" in line and "if (carreraElegida.isNotEmpty" in lines[i+2]:
        skip = False
        continue

    if "} else if (sonAfines(carreraElegida, top3)) {" in line:
        new_content.append("        } else if (_areaAfin(carreraElegida, top3)) {\n")
        continue

    if "Expanded(" in line and "child: StreamBuilder<QuerySnapshot>(" in lines[i+1]:
        skip = True
        
        # Inject new Expanded code
        new_content.append('''          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('respuestas').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                return FutureBuilder<List<Map<String, dynamic>>>(
                  future: _procesarDatos(snapshot.data!.docs),
                  builder: (context, asyncSnapshot) {
                    if (!asyncSnapshot.hasData) return const Center(child: CircularProgressIndicator());

                    List<Map<String, dynamic>> datosBase = asyncSnapshot.data!;

                    Set<String> gruposSet = {'Todos'};
                    for (var d in datosBase) {
                      if ((d['grupo'] as String).isNotEmpty) gruposSet.add(d['grupo'] as String);
                    }
                    List<String> gruposDisponibles = gruposSet.toList()..sort();
                    if (!gruposDisponibles.contains(_filtroGrupo)) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() { _filtroGrupo = 'Todos'; });
                      });
                    }

                    List<Map<String, dynamic>> filtrados = datosBase;
                    if (busqueda.isNotEmpty) {
                      filtrados = filtrados.where((d) => (d['nombre'] as String).toLowerCase().contains(busqueda)).toList();
                    }
                    if (_filtroGrupo != 'Todos') {
                      filtrados = filtrados.where((d) => (d['grupo'] as String) == _filtroGrupo).toList();
                    }

                    if (_ordenamiento == 'Nombre (A-Z)') {
                      filtrados.sort((a, b) => (a['nombre'] as String).compareTo(b['nombre'] as String));
                    } else if (_ordenamiento == 'Nombre (Z-A)') {
                      filtrados.sort((a, b) => (b['nombre'] as String).compareTo(a['nombre'] as String));
                    } else if (_ordenamiento == 'Riesgo (Alto - Bajo)') {
                      filtrados.sort((a, b) => (a['rango'] as int).compareTo(b['rango'] as int));
                    } else if (_ordenamiento == 'Riesgo (Bajo - Alto)') {
                      filtrados.sort((a, b) => (b['rango'] as int).compareTo(a['rango'] as int));
                    }

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _filtroGrupo,
                                      isExpanded: true,
                                      icon: const Icon(Icons.filter_list, color: Color(0xFF4BA0F0)),
                                      items: gruposDisponibles.map((g) {
                                        return DropdownMenuItem(value: g, child: Text(g, overflow: TextOverflow.ellipsis));
                                      }).toList(),
                                      onChanged: (v) { if (v != null) setState(() { _filtroGrupo = v; }); },
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _ordenamiento,
                                      isExpanded: true,
                                      icon: const Icon(Icons.sort, color: Color(0xFF4BA0F0)),
                                      items: ['Riesgo (Alto - Bajo)', 'Riesgo (Bajo - Alto)', 'Nombre (A-Z)', 'Nombre (Z-A)'].map((o) {
                                        return DropdownMenuItem(value: o, child: Text(o, overflow: TextOverflow.ellipsis));
                                      }).toList(),
                                      onChanged: (v) { if (v != null) setState(() { _ordenamiento = v; }); },
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (filtrados.isEmpty)
                          const Expanded(child: Center(child: Text('No hay alumnos que coincidan.')))
                        else
                          Expanded(
                            child: ListView.builder(
                              itemCount: filtrados.length,
                              itemBuilder: (context, index) {
                                final d = filtrados[index];
                                final rUsuario = d['rango'] as int;
                                final pronostico = rUsuario == 1 ? "Bajo" : (rUsuario == 2 ? "Medio" : "Alto");
                                final pronosticoColor = rUsuario == 1 ? Colors.greenAccent : (rUsuario == 2 ? Colors.orangeAccent : Colors.redAccent);
                                final top3 = d['top3'] as List<MapEntry<String, double>>;
                                final acumulador = d['acumulador'] as Map<String, double>;
                                final respuestasPorCarrera = d['respuestasPorCarrera'] as Map<String, List<Map<String, dynamic>>>;
                                final nombre = d['nombre'];
                                final respuestasUsuario = d['respuestas'] as List<QueryDocumentSnapshot>;

                                return Container(
                                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 15, offset: const Offset(0, 5)),
                                    ],
                                  ),
                                  child: ExpansionTile(
                                    title: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${nombre}', style: const TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 17)),
                                        Text('${respuestasUsuario.length} respuestas', style: const TextStyle(color: Color(0xFF4BA0F0), fontWeight: FontWeight.w600, fontSize: 14)),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Icon(Icons.warning_amber_rounded, size: 18, color: pronosticoColor),
                                            const SizedBox(width: 6),
                                            Text('Pronóstico Deserción: ${pronostico}', style: TextStyle(color: pronosticoColor, fontWeight: FontWeight.bold, fontSize: 14)),
                                          ],
                                        ),
                                      ],
                                    ),
                                    iconColor: const Color(0xFF4BA0F0),
                                    collapsedIconColor: const Color(0xFF4BA0F0),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                                        child: const Text('Top 3 afinidades', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 18)),
                                      ),
                                      ...top3.map((entry) {
                                        final i = top3.indexOf(entry);
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                                            child: Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                CircleAvatar(
                                                  backgroundColor: i == 0 ? const Color(0xFFFFD700) : (i == 1 ? const Color(0xFFC0C0C0) : const Color(0xFFCD7F32)),
                                                  child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(entry.key, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1565C0))),
                                                      const SizedBox(height: 4),
                                                      Text('${entry.value.toStringAsFixed(1)} pts', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1565C0), fontSize: 15)),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                      const Divider(height: 30, color: Colors.transparent),
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                                        child: const Text('Detalle por Categoría', style: TextStyle(color: Color(0xFF27096E), fontWeight: FontWeight.bold, fontSize: 18)),
                                      ),
                                      ...(acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).map((entry) {
                                        final carrera = entry.key;
                                        final puntaje = entry.value;
                                        final respuestas = respuestasPorCarrera[carrera] ?? [];

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                                          child: Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(color: const Color(0xFFF4F7FC), borderRadius: BorderRadius.circular(15)),
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text('${carrera} (${puntaje.toStringAsFixed(1)} pts)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF27096E))),
                                                const SizedBox(height: 6),
                                                if (respuestas.isEmpty)
                                                  const Text('No hay respuestas para esta categoría', style: TextStyle(color: Colors.black54))
                                                else
                                                  ...respuestas.map((resp) => ListTile(
                                                    title: Text('${resp['pregunta'] ?? 'Pregunta desconocida'} (Valor: ${resp['valor'] ?? 0})', style: const TextStyle(fontWeight: FontWeight.bold)),
                                                    subtitle: Text('${resp['respuesta'] ?? 'Sin respuesta'} '),
                                                  )),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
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
''')
        break

    if not skip:
        new_content.append(line)

with open(path, "w", encoding="utf-8") as f:
    f.writelines(new_content)
