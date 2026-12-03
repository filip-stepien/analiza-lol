import numpy as np
import pandas as pd
import pytest

from lol_ml.evaluation import (accuracy_by_gold_lead, accuracy_confidence_interval, compute_classification_metrics,
                               mcnemar_test)
from lol_ml.models import GoldLeadRule


def test_perfect_predictions_give_perfect_metrics():
    target = np.array([0, 1, 1, 0, 1])
    metrics = compute_classification_metrics(target, target, target.astype(float))
    assert all(value == pytest.approx(1.0) for value in metrics.values())


def test_metrics_for_known_confusion_matrix():
    target = np.array([1, 1, 1, 1, 0, 0, 0, 0])
    predicted = np.array([1, 1, 1, 0, 1, 0, 0, 0])  # TP=3, FN=1, FP=1, TN=3

    metrics = compute_classification_metrics(target, predicted, predicted.astype(float))

    assert metrics["dokładność"] == pytest.approx(0.75)
    assert metrics["precyzja"] == pytest.approx(0.75)
    assert metrics["czułość"] == pytest.approx(0.75)


def test_mcnemar_counts_disagreements():
    target = np.array([1, 1, 1, 1, 0, 0])
    model_a = np.array([1, 1, 1, 1, 0, 0])
    model_b = np.array([0, 0, 1, 1, 0, 1])

    only_a, only_b, p_value = mcnemar_test(target, model_a, model_b)

    assert (only_a, only_b) == (3, 0)
    assert p_value == pytest.approx(0.25)


def test_mcnemar_identical_models_are_not_different():
    target = np.array([1, 0, 1])
    assert mcnemar_test(target, target, target)[2] == 1.0


def test_confidence_interval_contains_observed_accuracy():
    low, high = accuracy_confidence_interval(720, 1000)
    assert low < 0.72 < high
    assert high - low < 0.06


def test_accuracy_by_gold_lead_groups_all_games():
    features = pd.DataFrame({"GoldDiff": [-5000, -2000, 0, 500, 2000, 4000]})
    target = pd.Series([0, 1, 1, 0, 1, 1])
    table = accuracy_by_gold_lead(GoldLeadRule().fit(features, target), features, target)

    assert table["liczba_meczów"].sum() == len(features)
    assert table.loc["Niebiescy 3k+", "dokładność"] == 1.0
    assert table.loc["Czerwoni 1-3k", "dokładność"] == 0.0
