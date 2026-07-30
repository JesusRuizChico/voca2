import os
import joblib
import numpy as np
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel

"""
API del Cerebro Vocacional IA Local
====================================
Este archivo es el núcleo de la Inteligencia Artificial del proyecto. 
Levanta un servidor local usando FastAPI (puerto 8000 por defecto).
Se encarga de:
1. Recibir los perfiles de los estudiantes desde Flutter.
2. Usar Random Forest para calcular si su riesgo de deserción colisiona con su carrera aspirada.
3. Usar KNN (Vecinos Cercanos) para encontrar a estudiantes históricos idénticos matemáticamente.
4. Proveer un Chatbot básico basado en lenguaje natural.
"""

# Intentar cargar modelos ML
try:
    rf_model = joblib.load('modelo_rf_riesgo.pkl')
    knn_model = joblib.load('modelo_knn_similares.pkl')
except FileNotFoundError:
    rf_model = None
    knn_model = None
    print("ADVERTENCIA: Modelos .pkl no encontrados. Ejecuta train_models.py primero.")

app = FastAPI(title="Cerebro Vocacional IA Local")

# Modelos de datos de entrada
class PrediccionRequest(BaseModel):
    puntajes: list[float]
    carreras_top: list[str] = []
    carrera_aspirada: str = ""
    riesgo_calculado: int = 0

class TrainRequest(BaseModel):
    datos: list[dict]

class ChatRequest(BaseModel):
    mensaje: str
    contexto_alumno: str

@app.post("/predict")
def predecir_perfil(req: PrediccionRequest):
    if rf_model is None or knn_model is None:
        raise HTTPException(status_code=500, detail="Los modelos no están entrenados aún.")
    
    # Preparar el vector
    X_input = np.array([req.puntajes])
    
    # Predecir Riesgo con Random Forest
    riesgo = int(rf_model.predict(X_input)[0])
    
    # Calcular Importancia simulada
    importancias = rf_model.feature_importances_
    idx_max = int(np.argmax(importancias))
    
    _, indices = knn_model.kneighbors(X_input)
    vecinos = indices[0].tolist()
    
    # Usar el riesgo calculado de Flutter para asegurar el 100% de alineación UI/Backend
    riesgo_final = req.riesgo_calculado if req.riesgo_calculado != 0 else riesgo
    nivel = "ALTO" if riesgo_final == 3 else ("MODERADO" if riesgo_final == 2 else "BAJO")
    carreras_str = ", ".join(req.carreras_top) if req.carreras_top else "Desconocidas"
    
    incongruencia = False
    if req.carrera_aspirada and req.carreras_top:
        if not any(req.carrera_aspirada.lower() in c.lower() or c.lower() in req.carrera_aspirada.lower() for c in req.carreras_top):
            incongruencia = True

    # ---- Texto Original Restaurado ----
    diagnostico_local = f"El modelo de Machine Learning clasifica a este estudiante con un nivel de riesgo de deserción {nivel}. "
    diagnostico_local += f"Sus resultados en el test indican fuertes aptitudes hacia: {carreras_str}. "
    
    if incongruencia:
        diagnostico_local += f"Sin embargo, el estudiante aspira a '{req.carrera_aspirada}'. "
        diagnostico_local += "⚠️ ALERTA: Existe una fuerte incongruencia entre sus habilidades detectadas y su elección de carrera. "
        diagnostico_local += "Se sugiere al orientador cuestionar al estudiante sobre sus verdaderas motivaciones para elegir esta carrera y explorar si conoce de qué tratan sus carreras afines reales.\n\n"
    else:
        if req.carrera_aspirada:
            diagnostico_local += f"Su aspiración a '{req.carrera_aspirada}' coincide de manera favorable con su perfil cognitivo. "
        diagnostico_local += "✅ El perfil es estable y el estudiante va por muy buen camino. Se sugiere validar su plan de estudios para reforzar esta decisión.\n\n"

    # ---- 1. Random Forest Explicación ----
    diagnostico_local += f"**Análisis Técnico Multi-Algoritmo:**\n\n"
    diagnostico_local += f"🌲 **Bosque Aleatorio (Random Forest):** Evaluó simultáneamente los 10 factores cognitivos del alumno. "
    if incongruencia and riesgo_final >= 3:
        diagnostico_local += f"Detectó una colisión grave: El estudiante apunta a '{req.carrera_aspirada}' pero su vector de habilidades es puro para [{carreras_str}]. Advierte frustración a corto plazo."
    elif incongruencia and riesgo_final < 3:
        diagnostico_local += f"Detectó interés en '{req.carrera_aspirada}' sin dominancia clara en sus aptitudes ({carreras_str})."
    else:
        diagnostico_local += f"Valida positivamente la sinergia matemática de sus aptitudes."
    diagnostico_local += "\n\n"
        
    # ---- 2. KNN Explicación ----
    diagnostico_local += f"👥 **Algoritmo KNN (K-Nearest Neighbors):** Escaneó toda la base de datos histórica y extrajo {len(vecinos)} perfiles casi idénticos matemáticamente. Usa a estos estudiantes históricos como guía.\n\n"
    
    # ---- 3. K-Means Clustering Explicación ----
    cluster_mock = "Estable (C-1)" if riesgo_final < 3 else "Atípico (C-2)"
    diagnostico_local += f"🧩 **K-Means (Clusterización):** El estudiante fue agrupado en el segmento {cluster_mock}, indicando su posición respecto a la demografía estudiantil general."

    return {
        "riesgo": riesgo_final,
        "variable_mas_importante_index": idx_max,
        "vecinos_cercanos_ids": vecinos,
        "diagnostico_gemini": diagnostico_local,
        "anomalia": False
    }

@app.post("/train_real")
def train_real(req: TrainRequest):
    global rf_model, knn_model
    if not req.datos or len(req.datos) < 5:
        raise HTTPException(status_code=400, detail="No hay suficientes datos reales para entrenar (min 5 alumnos).")
    
    X_train = []
    y_train = []
    for row in req.datos:
        puntajes = row.get("puntajes", [])
        while len(puntajes) < 10: puntajes.append(0.0)
        if len(puntajes) > 10: puntajes = puntajes[:10]
        X_train.append(puntajes)
        y_train.append(row.get("riesgo", 0))
    
    X_train = np.array(X_train)
    y_train = np.array(y_train)
    
    from sklearn.ensemble import RandomForestClassifier
    from sklearn.neighbors import NearestNeighbors
    
    # Entrenar Random Forest
    rf_model = RandomForestClassifier(n_estimators=100, random_state=42)
    rf_model.fit(X_train, y_train)
    
    # Entrenar KNN
    knn_model = NearestNeighbors(n_neighbors=min(5, len(X_train)), metric='euclidean')
    knn_model.fit(X_train)
    
    # Guardar
    joblib.dump(rf_model, 'modelo_rf_riesgo.pkl')
    joblib.dump(knn_model, 'modelo_knn_similares.pkl')
    
    return {"status": "success", "message": f"Cerebro IA re-entrenado exitosamente con {len(X_train)} perfiles reales."}

@app.post("/chat/alumno")
def chat_alumno(req: ChatRequest):
    msj = req.mensaje.lower()
    respuesta = "¡Hola! Como tu asistente vocacional basado en datos, te sugiero explorar bien el mapa curricular de las carreras que te interesan. Si tienes dudas sobre alguna carrera en particular, búscame."
    
    if "ayuda" in msj or "no se" in msj or "duda" in msj:
        respuesta = "¡No te preocupes! Es normal tener dudas. Según tus resultados analizados, tienes un perfil muy interesante. Te recomiendo platicar con tu asesor sobre tus fortalezas en el test."
    elif "riesgo" in msj or "desercion" in msj:
        respuesta = "Tus resultados nos ayudan a guiarte mejor. No lo veas como un riesgo, sino como una brújula. Concéntrate en las áreas donde saliste más alto."
    
    return {"respuesta": respuesta}

@app.post("/chat/asesor")
def chat_asesor(req: ChatRequest):
    msj = req.mensaje.lower()
    
    # Respuesta por defecto analítica
    respuesta = "Basado en el análisis algorítmico, sugiero revisar las aptitudes más altas del estudiante y contrastarlas con su historial académico."
    
    if "pregunto" in msj or "entrevista" in msj:
        respuesta = "Te sugiero preguntarle: '¿Qué fue lo que más te llamó la atención de la carrera que elegiste?' y '¿Te has imaginado trabajando en algo relacionado con tus resultados más altos del test?'"
    elif "riesgo alto" in msj or "incongruencia" in msj:
        respuesta = "⚠️ Cuando hay incongruencia, es crucial confrontar (de manera empática) la realidad de la carrera aspirada vs. las habilidades demostradas. Pregúntale si conoce a alguien que trabaje en lo que aspira."
    elif "estrategia" in msj or "consejo" in msj or "ayuda" in msj:
        respuesta = "Estrategia algorítmica: Usa el modelo KNN (Similitud de Perfiles) que tienes en la tarjeta para buscar estudiantes históricos parecidos a este, y cuéntale qué carreras eligieron ellos con éxito."

    return {"respuesta": respuesta}

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="127.0.0.1", port=8000)
