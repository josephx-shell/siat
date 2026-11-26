"""Entrena el modelo de inasistencia del SIAT.

Lee el registro de tutorías (datos/tutorias_siat.csv), repite la limpieza del
notebook de EDA y entrena un Pipeline de scikit-learn que recibe los datos
"crudos" de una cita y devuelve la probabilidad de que el estudiante NO asista.

Uso:
    python entrenar.py

Genera:
    salidas/modelo_inasistencia.joblib  -> lo carga el backend
    salidas/metricas.json               -> métricas en el conjunto de prueba
"""
import json
from pathlib import Path

import joblib
import pandas as pd
from sklearn.compose import ColumnTransformer
from sklearn.impute import KNNImputer, SimpleImputer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import (accuracy_score, f1_score, precision_score,
                             recall_score, roc_auc_score)
from sklearn.model_selection import StratifiedKFold, cross_val_score, train_test_split
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import FunctionTransformer, OneHotEncoder, OrdinalEncoder, StandardScaler

from transformaciones import NOMINALES, NUMERICAS, ORDINALES, recortar, variables_de_fecha

AQUI = Path(__file__).parent
DATOS = AQUI / "datos" / "tutorias_siat.csv"
SALIDAS = AQUI / "salidas"

# Variables que se conocen ANTES de la tutoría (sin fuga de información)
ENTRADAS = NUMERICAS + ORDINALES + NOMINALES


def limpiar(df: pd.DataFrame) -> pd.DataFrame:
    """Limpieza estructural (paso 3.0 del notebook) y reglas de negocio."""
    df = df.drop_duplicates().copy()
    for col in ["carrera", "modalidad"]:
        df[col] = df[col].str.strip().str.title()
    df["carrera"] = df["carrera"].str.replace(" De ", " de ")
    # Las rechazadas nunca se realizan: no aportan a predecir la asistencia
    df = df[df["estado_solicitud"] != "Rechazada"]
    return df


def construir_pipeline() -> Pipeline:
    numericas = Pipeline([
        ("reglas", FunctionTransformer(recortar)),
        ("imputar", KNNImputer(n_neighbors=5)),
        ("escalar", StandardScaler()),
    ])
    ordinales = Pipeline([
        ("imputar", SimpleImputer(strategy="most_frequent")),
        ("codificar", OrdinalEncoder(categories=[["Baja", "Media", "Alta"],
                                                 ["Mañana", "Tarde", "Noche"]])),
        ("escalar", StandardScaler()),
    ])
    nominales = Pipeline([
        ("imputar", SimpleImputer(strategy="most_frequent")),
        ("codificar", OneHotEncoder(handle_unknown="ignore")),
    ])
    preparar = ColumnTransformer([
        ("num", numericas, NUMERICAS),
        ("ord", ordinales, ORDINALES),
        ("nom", nominales, NOMINALES),
    ])
    return Pipeline([
        ("preparar", preparar),
        ("modelo", LogisticRegression(max_iter=2000, class_weight="balanced")),
    ])


def main() -> None:
    df = variables_de_fecha(limpiar(pd.read_csv(DATOS)))
    X = df[ENTRADAS]
    y = (df["asistio"] == "No").astype(int)  # 1 = no asiste (la clase que nos interesa)

    X_tr, X_te, y_tr, y_te = train_test_split(X, y, test_size=0.2, stratify=y, random_state=42)
    pipe = construir_pipeline().fit(X_tr, y_tr)

    pred = pipe.predict(X_te)
    prob = pipe.predict_proba(X_te)[:, 1]
    cv_auc = cross_val_score(construir_pipeline(), X, y, scoring="roc_auc",
                             cv=StratifiedKFold(5, shuffle=True, random_state=1))
    metricas = {
        "modelo": "Regresión logística (class_weight=balanced)",
        "registros_entrenamiento": int(len(X_tr)),
        "registros_prueba": int(len(X_te)),
        "exactitud": round(accuracy_score(y_te, pred), 3),
        "precision_no_asiste": round(precision_score(y_te, pred), 3),
        "recall_no_asiste": round(recall_score(y_te, pred), 3),
        "f1_no_asiste": round(f1_score(y_te, pred), 3),
        "auc_prueba": round(roc_auc_score(y_te, prob), 3),
        "auc_validacion_cruzada": round(float(cv_auc.mean()), 3),
    }

    SALIDAS.mkdir(exist_ok=True)
    # Se reentrena con todos los datos para la versión que sirve el backend
    final = construir_pipeline().fit(X, y)
    joblib.dump({"pipeline": final, "entradas": ENTRADAS}, SALIDAS / "modelo_inasistencia.joblib")
    (SALIDAS / "metricas.json").write_text(json.dumps(metricas, indent=2, ensure_ascii=False))
    print(json.dumps(metricas, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
