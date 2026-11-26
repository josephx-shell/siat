"""Entrena el modelo de inasistencia del SIAT con un árbol de decisión.

Lee el registro de tutorías (datos/tutorias_siat.csv), repite la limpieza del
notebook de EDA y entrena un Pipeline de scikit-learn que recibe los datos
"crudos" de una cita y devuelve la probabilidad de que el estudiante NO asista.

La profundidad del árbol se elige con GridSearchCV (validación cruzada). Como
referencia se entrena también una regresión logística y se comparan.

Uso:
    python entrenar.py

Genera:
    salidas/modelo_inasistencia.joblib  -> lo carga el backend
    salidas/metricas.json               -> métricas del árbol y de la referencia
    salidas/reglas_arbol.txt            -> las reglas del árbol en texto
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
from sklearn.model_selection import (GridSearchCV, StratifiedKFold, cross_val_score,
                                     train_test_split)
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import FunctionTransformer, OneHotEncoder, OrdinalEncoder, StandardScaler
from sklearn.tree import DecisionTreeClassifier, export_text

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


def construir_pipeline(modelo=None) -> Pipeline:
    numericas = Pipeline([
        ("reglas", FunctionTransformer(recortar, feature_names_out="one-to-one")),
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
        ("modelo", modelo or DecisionTreeClassifier(class_weight="balanced", random_state=42)),
    ])


# Hiperparámetros que prueba GridSearchCV para el árbol
REJILLA_ARBOL = {
    "modelo__max_depth": [2, 3, 4, 5, 6, 8],
    "modelo__min_samples_leaf": [5, 10, 20, 40],
}
CV = StratifiedKFold(5, shuffle=True, random_state=1)


def evaluar(pipe: Pipeline, X_te, y_te, X, y) -> dict:
    pred = pipe.predict(X_te)
    prob = pipe.predict_proba(X_te)[:, 1]
    cv_auc = cross_val_score(pipe, X, y, scoring="roc_auc", cv=CV)
    return {
        "exactitud": round(accuracy_score(y_te, pred), 3),
        "precision_no_asiste": round(precision_score(y_te, pred, zero_division=0), 3),
        "recall_no_asiste": round(recall_score(y_te, pred), 3),
        "f1_no_asiste": round(f1_score(y_te, pred), 3),
        "auc_prueba": round(roc_auc_score(y_te, prob), 3),
        "auc_validacion_cruzada": round(float(cv_auc.mean()), 3),
    }


def reglas_del_arbol(pipe: Pipeline) -> str:
    nombres = list(pipe.named_steps["preparar"].get_feature_names_out())
    nombres = [n.split("__", 1)[1] for n in nombres]
    arbol = pipe.named_steps["modelo"]
    importancias = sorted(zip(arbol.feature_importances_, nombres), reverse=True)
    texto = export_text(arbol, feature_names=nombres, show_weights=True)
    top = "\n".join(f"  {n}: {i:.3f}" for i, n in importancias if i > 0)
    return ("Reglas del árbol (valores numéricos estandarizados; clase 1 = no asiste)\n\n"
            f"{texto}\nImportancia de las variables:\n{top}\n")


def main() -> None:
    df = variables_de_fecha(limpiar(pd.read_csv(DATOS)))
    X = df[ENTRADAS]
    y = (df["asistio"] == "No").astype(int)  # 1 = no asiste (la clase que nos interesa)
    X_tr, X_te, y_tr, y_te = train_test_split(X, y, test_size=0.2, stratify=y, random_state=42)

    # 1) Árbol de decisión: se busca la mejor profundidad con validación cruzada
    busqueda = GridSearchCV(construir_pipeline(), REJILLA_ARBOL, scoring="roc_auc", cv=CV)
    busqueda.fit(X_tr, y_tr)
    params = {k.replace("modelo__", ""): v for k, v in busqueda.best_params_.items()}
    arbol = busqueda.best_estimator_

    # 2) Referencia: regresión logística con el mismo preprocesamiento
    logistica = construir_pipeline(LogisticRegression(max_iter=2000, class_weight="balanced"))
    logistica.fit(X_tr, y_tr)

    metricas = {
        "modelo": "Árbol de decisión (class_weight=balanced)",
        "hiperparametros": params,
        "registros_entrenamiento": int(len(X_tr)),
        "registros_prueba": int(len(X_te)),
        **evaluar(arbol, X_te, y_te, X, y),
        "referencia_regresion_logistica": evaluar(logistica, X_te, y_te, X, y),
    }

    SALIDAS.mkdir(exist_ok=True)
    # Versión final: el árbol con los mejores hiperparámetros, entrenado con todos los datos
    final = construir_pipeline(DecisionTreeClassifier(
        class_weight="balanced", random_state=42, **params)).fit(X, y)
    joblib.dump({"pipeline": final, "entradas": ENTRADAS, "version": "arbol-v1"},
                SALIDAS / "modelo_inasistencia.joblib")
    (SALIDAS / "metricas.json").write_text(json.dumps(metricas, indent=2, ensure_ascii=False))
    (SALIDAS / "reglas_arbol.txt").write_text(reglas_del_arbol(final))
    print(json.dumps(metricas, indent=2, ensure_ascii=False))
    print("\n" + reglas_del_arbol(final))


if __name__ == "__main__":
    main()
