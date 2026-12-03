"""Moduł uczenia modeli: definicje modeli, siatki hiperparametrów i uczenie z walidacją krzyżową."""
import time
from typing import Any, NamedTuple

import numpy as np
from sklearn.base import BaseEstimator, ClassifierMixin
from sklearn.dummy import DummyClassifier
from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.model_selection import GridSearchCV, StratifiedKFold
from sklearn.naive_bayes import GaussianNB
from sklearn.neighbors import KNeighborsClassifier
from sklearn.neural_network import MLPClassifier
from sklearn.pipeline import Pipeline
from sklearn.preprocessing import StandardScaler
from sklearn.tree import DecisionTreeClassifier

from lol_ml.preprocessing import RANDOM_SEED

CV_FOLDS = 5


class GoldLeadRule(ClassifierMixin, BaseEstimator):
    """Reguła bazowa bez uczenia: wygrywa drużyna z przewagą złota po 10 minutach."""

    def __init__(self, column="GoldDiff"):
        self.column = column

    def fit(self, features, target):
        self.classes_ = np.array([0, 1])
        return self

    def predict_proba(self, features):
        # Logistyczne "spłaszczenie" przewagi złota, żeby reguła miała też krzywą ROC.
        blue_probability = 1 / (1 + np.exp(-np.asarray(features[self.column], dtype=float) / 1000))
        return np.column_stack([1 - blue_probability, blue_probability])

    def predict(self, features):
        return (np.asarray(features[self.column]) > 0).astype(int)


class ModelSpec(NamedTuple):
    estimator: Any
    param_grid: dict
    scale_features: bool
    description: str


def build_model_specs(seed=RANDOM_SEED):
    """Modele porównywane w analizie. Siatki są małe - zbiór jest prosty i pozwala to szybko uczyć."""
    return {
        "Klasa większościowa": ModelSpec(
            DummyClassifier(strategy="most_frequent"), {}, False,
            "punkt odniesienia: zawsze przewiduje częstszą klasę"),
        "Reguła: przewaga złota": ModelSpec(
            GoldLeadRule(), {}, False,
            "punkt odniesienia: wygrywa drużyna z przewagą złota"),
        "Regresja logistyczna": ModelSpec(
            LogisticRegression(max_iter=2000),
            {"model__C": [0.001, 0.01, 0.1, 1, 10]}, True,
            "model liniowy, prawdopodobieństwo z funkcji logistycznej"),
        "Naiwny Bayes": ModelSpec(
            GaussianNB(), {}, True,
            "rozkłady normalne cech, założenie niezależności"),
        "k najbliższych sąsiadów": ModelSpec(
            KNeighborsClassifier(),
            {"model__n_neighbors": [15, 51, 101, 201], "model__weights": ["uniform", "distance"]}, True,
            "głosowanie k najbliższych meczów w przestrzeni cech"),
        "Drzewo decyzyjne": ModelSpec(
            DecisionTreeClassifier(random_state=seed),
            {"model__max_depth": [2, 3, 4, 6, 8], "model__min_samples_leaf": [20, 50, 100]}, False,
            "zestaw reguł progowych, łatwy do interpretacji"),
        "Las losowy": ModelSpec(
            RandomForestClassifier(n_estimators=300, random_state=seed, n_jobs=-1),
            {"model__max_depth": [4, 8, None], "model__min_samples_leaf": [5, 20, 50]}, False,
            "zespół drzew uczonych na losowych próbach"),
        "Gradient boosting": ModelSpec(
            HistGradientBoostingClassifier(random_state=seed),
            {"model__learning_rate": [0.03, 0.1], "model__max_depth": [2, 3], "model__max_iter": [100, 300]},
            False,
            "kolejne drzewa poprawiają błędy poprzednich"),
        "Sieć neuronowa (MLP)": ModelSpec(
            MLPClassifier(max_iter=1000, early_stopping=True, random_state=seed),
            {"model__hidden_layer_sizes": [(16,), (32, 16)], "model__alpha": [0.001, 0.1, 1.0]}, True,
            "perceptron wielowarstwowy z wczesnym zatrzymaniem"),
    }


def build_pipeline(estimator, scale_features):
    steps = [("scaler", StandardScaler())] if scale_features else []
    return Pipeline(steps + [("model", estimator)])


class TrainedModel(NamedTuple):
    pipeline: Pipeline
    best_params: dict
    cv_accuracy: np.ndarray
    training_seconds: float


def strip_step_prefix(params):
    return {name.removeprefix("model__"): value for name, value in params.items()}


def train_model(spec, features_train, target_train, cv_folds=CV_FOLDS, seed=RANDOM_SEED):
    """Strojenie hiperparametrów (przeszukiwanie siatki + k-krotna walidacja krzyżowa) i uczenie."""
    folds = StratifiedKFold(n_splits=cv_folds, shuffle=True, random_state=seed)
    search = GridSearchCV(build_pipeline(spec.estimator, spec.scale_features), spec.param_grid or [{}],
                          scoring="accuracy", cv=folds, refit=True,
                          # równoległość tylko przy przeszukiwaniu siatki - bez niej koszt startu procesów
                          # zawyżałby czas uczenia modeli bez hiperparametrów
                          n_jobs=-1 if spec.param_grid else None)
    started = time.perf_counter()
    search.fit(features_train, target_train)
    elapsed = time.perf_counter() - started
    fold_scores = np.array([search.cv_results_[f"split{fold}_test_score"][search.best_index_]
                            for fold in range(cv_folds)])
    return TrainedModel(search.best_estimator_, strip_step_prefix(search.best_params_), fold_scores, elapsed)


def train_all_models(specs, features_train, target_train, cv_folds=CV_FOLDS, seed=RANDOM_SEED):
    return {name: train_model(spec, features_train, target_train, cv_folds, seed) for name, spec in specs.items()}
