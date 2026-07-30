import os
import pandas as pd
import numpy as np
from sklearn.ensemble import RandomForestClassifier
from sklearn.neighbors import NearestNeighbors
import joblib

"""
Script de Inicialización de Modelos de Inteligencia Artificial
============================================================
Este script se utiliza para generar modelos base (Dummy Models) de Random Forest y KNN
la primera vez que se despliega el sistema, para evitar que FastAPI falle por archivos faltantes.
En producción, la aplicación de Flutter tiene un botón "Entrenar IA con Base de Datos Real"
que sobreescribirá los modelos generados por este script, inyectándole los alumnos de Firebase.
"""

# Este script simula la primera carga de entrenamiento. 
# Cuando tengamos tu Excel real de Firebase, reemplazaremos los datos generados por el Excel.

def train_dummy_models():
    print("Generando datos simulados para entrenar el Cerebro IA inicial...")
    
    # 1. Simulación de Datos de 10 Categorías (Rango de 0 a 150 puntos por categoría)
    np.random.seed(42)
    X_train = np.random.randint(0, 150, size=(100, 10))
    
    # Simulación de riesgo (0: Bajo, 1: Medio, 2: Alto)
    # Hacemos que el riesgo correlacione ligeramente con puntajes muy bajos para mayor realismo.
    y_train_risk = np.where(X_train.mean(axis=1) < 40, 2, np.where(X_train.mean(axis=1) < 80, 1, 0))
    
    print("Entrenando Random Forest Classifier...")
    rf_model = RandomForestClassifier(n_estimators=100, random_state=42)
    rf_model.fit(X_train, y_train_risk)
    
    print("Entrenando K-Nearest Neighbors (Búsqueda de Perfiles Similares)...")
    knn_model = NearestNeighbors(n_neighbors=5, metric='euclidean')
    knn_model.fit(X_train)
    
    print("Exportando modelos a archivos .pkl...")
    joblib.dump(rf_model, 'modelo_rf_riesgo.pkl')
    joblib.dump(knn_model, 'modelo_knn_similares.pkl')
    
    print("¡Modelos entrenados y guardados con éxito!")

if __name__ == "__main__":
    train_dummy_models()
