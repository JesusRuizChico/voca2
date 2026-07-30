# 🎓 Sistema Vocacional Inteligente (IA + Flutter)

![Flutter](https://img.shields.io/badge/Flutter-%2302569B.svg?style=for-the-badge&logo=Flutter&logoColor=white)
![FastAPI](https://img.shields.io/badge/FastAPI-005571?style=for-the-badge&logo=fastapi)
![Python](https://img.shields.io/badge/python-3670A0?style=for-the-badge&logo=python&logoColor=ffdd54)
![Firebase](https://img.shields.io/badge/firebase-%23039BE5.svg?style=for-the-badge&logo=firebase)

Plataforma integral de orientación vocacional impulsada por Inteligencia Artificial. Permite a los estudiantes realizar pruebas psicométricas y a los orientadores (administradores) analizar los perfiles mediante **Machine Learning** (Random Forest, K-Nearest Neighbors y K-Means) para prevenir riesgos de deserción escolar temprana.

> [!IMPORTANT]
> **Aviso para nuevos desarrolladores:** Este proyecto ha sido reestructurado modularmente (Domain-Driven Design). Antes de modificar el código, por favor revisa el archivo `manual_tecnico.tex` y `manual_usuario.tex` ubicados en la raíz del proyecto. Estos contienen toda la explicación arquitectónica y matemática. **Toda la información necesaria está documentada ahí.**

---

## 🏗️ Arquitectura del Sistema

El proyecto está dividido en dos grandes bloques que se comunican por protocolo HTTP:
1. **Frontend (Flutter):** Interfaz gráfica multiplataforma. Gestiona la autenticación, los test de los alumnos y la parametrización de riesgos usando Firebase como motor de persistencia en tiempo real.
2. **Backend (Python / FastAPI):** Motor de Inteligencia Artificial que procesa los vectores matemáticos de los estudiantes para predecir colisiones de intereses, calcular distancias euclidianas (KNN) y agrupar demografías (Clusters).

---

## 🚀 Guía Rápida de Ejecución

Sigue estos pasos estrictamente para levantar el entorno de desarrollo local. No omitas ningún paso.

### 1. Requisitos Previos
* [Flutter SDK](https://docs.flutter.dev/get-started/install) instalado.
* [Python 3.9+](https://www.python.org/downloads/) instalado.
* Credenciales de Firebase (asegúrate de que los archivos `google-services.json` y `GoogleService-Info.plist` estén en sus respectivas carpetas de Android e iOS si migras de base de datos).

### 2. Levantar el Backend (Inteligencia Artificial)
El servidor de Python **debe** estar corriendo antes de probar las funciones de diagnóstico en la app.

Abre una terminal en la raíz del proyecto y ejecuta:

```bash
# 1. Entrar a la carpeta del motor IA
cd backend_ia

# 2. Instalar dependencias
pip install -r requirements.txt

# 3. Entrenar y generar los modelos iniciales (Obligatorio la primera vez)
python train_models.py

# 4. Levantar el servidor FastAPI
python main.py
```
> [!NOTE]
> El servidor quedará escuchando en `http://127.0.0.1:8000`. Si despliegas esto en la nube (ej. AWS, Heroku, Render), deberás actualizar las URLs en `encuestas_contestadas_page.dart` y `chatbot_page.dart`.

### 3. Levantar el Frontend (Flutter App)
Abre otra ventana de terminal en la raíz del proyecto y ejecuta:

```bash
# 1. Descargar paquetes de Dart
flutter pub get

# 2. Ejecutar la aplicación (ejemplo en Windows de escritorio)
flutter run -d windows
```

---

## 📂 Estructura de Directorios (Frontend)
El código de la aplicación se encuentra en `lib/pages/` organizado de la siguiente manera:
* 🔐 `auth/` - Pantallas de Inicio de Sesión y Registro.
* 👨‍🎓 `student/` - Flujo del alumno (Test y Resultados).
* ⚙️ `admin/` - Dashboard de administrador y gestión de Estratos de Riesgo.
* 📊 `surveys/` - Visualización general y generación de Diagnósticos IA.
* 🤖 `shared/` - Componentes globales, destacando el **Chatbot Local**.

---

## 📚 Documentación Completa (Manuales)
Si requieres entender a profundidad cómo funciona el motor matemático, cómo se inyectan las variables, o cómo el Chatbot intercepta alumnos específicos para sugerir preguntas psicoeducativas de confrontación, compila los manuales incluidos:
* `manual_tecnico.tex`: Arquitectura y fórmulas.
* `manual_usuario.tex`: Guía operativa.

*Puedes abrirlos en cualquier editor de texto o compilarlos a PDF usando herramientas como [Overleaf](https://www.overleaf.com/).*
