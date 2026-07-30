/// NÚCLEO MATEMÁTICO DE DATOS (Procesador)
/// ==============================================================
/// Esta clase es el motor de cálculo del Front-End.
/// Se encarga de transformar las respuestas en bruto de Firebase en:
/// 1. Sumatorias por categoría (Mecatrónica, Sistemas, etc.).
/// 2. Búsqueda de la carrera aspirada (`grupoUsuario`) dentro del ranking del alumno.
/// 3. Cálculo de Nivel de Riesgo (`rUsuario`) de forma dinámica usando los Estratos
///    (1: Bajo, 2: Medio, 3+: Alto) definidos por el administrador.
import 'package:cloud_firestore/cloud_firestore.dart';

class DatosProcesador {
  static String normalizeCarrera(String c) {
    return c.toLowerCase().replaceAll(RegExp(r'[^a-z0-9áéíóúüñ]'), '');
  }

  static String toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.trim().toLowerCase().split(RegExp(r'\s+')).map((word) {
      if (word.isEmpty) return '';
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  static Future<Map<String, Map<String, String>>> getAllUsuariosMap() async {
    final doc = await FirebaseFirestore.instance.collection('usuarios').get();
    Map<String, Map<String, String>> usuariosData = {};
    for (var d in doc.docs) {
      final data = d.data();
      usuariosData[d.id] = {
        'nombre': data['nombre']?.toString() ?? 'Usuario sin nombre',
        'correo': data['correo']?.toString() ?? 'Sin correo',
        'grupo': data['grupo']?.toString() ?? 'No especificado',
        'folio': data['folio']?.toString() ?? 'Sin folio',
      };
    }
    return usuariosData;
  }

  static Future<List<Map<String, dynamic>>> procesarDatosEncuestas(List<QueryDocumentSnapshot> respuestas) async {
    Map<String, List<QueryDocumentSnapshot>> respuestasPorUsuario = {};
    for (var doc in respuestas) {
      final data = doc.data() as Map<String, dynamic>;
      final usuarioId = (data['usuarioId'] ?? 'desconocido').toString();
      respuestasPorUsuario.putIfAbsent(usuarioId, () => []).add(doc);
    }

    final usuariosMap = await getAllUsuariosMap();

    final carrerasSnap = await FirebaseFirestore.instance.collection('carreras').get();
    int totalCarreras = carrerasSnap.docs.isNotEmpty ? carrerasSnap.docs.length : 30;

    final docEstratos = await FirebaseFirestore.instance.collection('configuracion').doc('estratos_config').get();
    List<dynamic> estratos = [];
    if (docEstratos.exists && docEstratos.data() != null && docEstratos.data()!['estratos'] != null) {
      estratos = docEstratos.data()!['estratos'];
    }

    List<Map<String, dynamic>> listaFinal = [];
    for (var entry in respuestasPorUsuario.entries) {
      String uId = entry.key;
      final respuestasUsuario = entry.value;
      var userData = usuariosMap[uId] ?? {
        'nombre': 'Usuario no encontrado',
        'correo': 'Sin correo',
        'grupo': 'No especificado',
        'folio': 'Sin folio',
      };
      
      Map<String, double> acumulador = {};
      Map<String, List<Map<String, dynamic>>> respuestasPorCarrera = {};
      
      respuestasUsuario.sort((a, b) {
        final dataA = a.data() as Map<String, dynamic>;
        final dataB = b.data() as Map<String, dynamic>;
        final fechaA = dataA['fecha'] as Timestamp?;
        final fechaB = dataB['fecha'] as Timestamp?;
        if (fechaA == null || fechaB == null) return 0;
        return fechaB.compareTo(fechaA);
      });

      QueryDocumentSnapshot? docValido;
      for (var doc in respuestasUsuario) {
        final data = doc.data() as Map<String, dynamic>;
        bool tieneDuplicados = false;
        final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;
        
        if (puntajesPorCarrera != null) {
          for (var carrera in puntajesPorCarrera.keys) {
            final respCrudas = data[carrera];
            if (respCrudas != null && respCrudas is List) {
              Set<String> preguntasVistas = {};
              for (var r in respCrudas) {
                if (r is Map) {
                  final p = r['pregunta']?.toString() ?? '';
                  if (preguntasVistas.contains(p)) {
                    tieneDuplicados = true;
                    break;
                  }
                  preguntasVistas.add(p);
                }
              }
            }
            if (tieneDuplicados) break;
          }
        }
        
        if (!tieneDuplicados) {
          docValido = doc;
          break;
        }
      }

      docValido ??= respuestasUsuario.first;

      final data = docValido.data() as Map<String, dynamic>;
      final puntajesPorCarrera = data['puntajesPorCarrera'] as Map<String, dynamic>?;
      
      if (puntajesPorCarrera != null) {
        puntajesPorCarrera.forEach((originalCarrera, puntaje) {
          String carrera = originalCarrera.replaceAll('Mecatrónica- Área', 'Mecatrónica, Área');
          final valorDouble = (puntaje is num) ? puntaje.toDouble() : 0.0;
          acumulador[carrera] = (acumulador[carrera] ?? 0.0) + valorDouble;

          final respCrudas = data[originalCarrera];
          if (respCrudas != null && respCrudas is List) {
            respuestasPorCarrera[carrera] = List<Map<String, dynamic>>.from(respCrudas);
          }
        });
      }

      final top3Afinidades = acumulador.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
      final top3 = top3Afinidades.take(3).toList();

      String grupoUsuario = userData['grupo']?.toString().trim() ?? '';
      
      int posicionCarrera = 999;
      String grupoNormalizado = normalizeCarrera(grupoUsuario);
      for (int i = 0; i < top3Afinidades.length; i++) {
        if (normalizeCarrera(top3Afinidades[i].key) == grupoNormalizado) {
          posicionCarrera = i + 1;
          break;
        }
      }

      if (posicionCarrera == 999) {
        posicionCarrera = totalCarreras;
      }

      int rUsuario = estratos.isNotEmpty ? estratos.length : 3;
      String mensajeUsuario = "Tu carrera no figuró entre los primeros resultados. En breve, el asesor se comunicará contigo para brindarte retroalimentación.";
      
      if (estratos.isNotEmpty) {
        estratos.sort((a, b) => (a['limitePorcentaje'] as num).compareTo(b['limitePorcentaje'] as num));
        for (int i = 0; i < estratos.length; i++) {
          double limite = (estratos[i]['limitePorcentaje'] as num).toDouble();
          int posMax = ((limite / 100) * totalCarreras).ceil();
          if (posicionCarrera <= posMax) {
            rUsuario = i + 1;
            mensajeUsuario = estratos[i]['mensaje'] ?? mensajeUsuario;
            break;
          }
        }
      } else {
        if (posicionCarrera <= 3) rUsuario = 1;
        else if (posicionCarrera <= 10) rUsuario = 2;
      }

      listaFinal.add({
        'uId': uId,
        'nombre': toTitleCase(userData['nombre'] ?? 'Desconocido'),
        'correo': userData['correo'] ?? 'Sin correo',
        'folio': userData['folio'] ?? 'Sin folio',
        'grupo': grupoUsuario,
        'rango': rUsuario,
        'mensajeUsuario': mensajeUsuario,
        'tiempoSegundos': data['tiempoSegundos'] ?? 0,
        'docValido': docValido,
        'respuestas': respuestasUsuario,
        'top3': top3,
        'acumulador': acumulador,
        'respuestasPorCarrera': respuestasPorCarrera,
      });
    }
    return listaFinal;
  }
}
