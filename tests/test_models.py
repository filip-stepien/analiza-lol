import numpy as np
import pandas as pd
import pytest

from lol_ml.models import GoldLeadRule, build_model_specs, train_model
from lol_ml.preprocessing import build_features, clean_data


@pytest.fixture(scope="module")
def small_dataset(raw_games):
    games = clean_data(raw_games.sample(800, random_state=0))
    return build_features(games), games["blueWins"]


def test_gold_lead_rule_predicts_team_with_more_gold():
    features = pd.DataFrame({"GoldDiff": [-500, 0, 1200]})
    rule = GoldLeadRule().fit(features, None)

    np.testing.assert_array_equal(rule.predict(features), [0, 0, 1])
    probabilities = rule.predict_proba(features)
    np.testing.assert_allclose(probabilities.sum(axis=1), 1)
    assert probabilities[2, 1] > 0.5 > probabilities[0, 1]


@pytest.mark.parametrize("model_name", list(build_model_specs()))
def test_every_model_trains_and_predicts(model_name, small_dataset):
    features, target = small_dataset
    spec = build_model_specs()[model_name]

    trained = train_model(spec, features, target, cv_folds=3)

    assert len(trained.cv_accuracy) == 3
    assert all(not name.startswith("model__") for name in trained.best_params)
    probabilities = trained.pipeline.predict_proba(features)
    assert probabilities.shape == (len(features), 2)
    assert set(np.unique(trained.pipeline.predict(features))) <= {0, 1}


def test_learning_models_beat_majority_baseline(small_dataset):
    features, target = small_dataset
    specs = build_model_specs()

    baseline = train_model(specs["Klasa większościowa"], features, target, cv_folds=3)
    logistic = train_model(specs["Regresja logistyczna"], features, target, cv_folds=3)

    assert logistic.cv_accuracy.mean() > baseline.cv_accuracy.mean() + 0.1


def test_grid_search_picks_parameters_from_grid(small_dataset):
    features, target = small_dataset
    spec = build_model_specs()["Drzewo decyzyjne"]

    trained = train_model(spec, features, target, cv_folds=3)

    assert trained.best_params["max_depth"] in spec.param_grid["model__max_depth"]
    assert trained.pipeline.named_steps["model"].max_depth == trained.best_params["max_depth"]
