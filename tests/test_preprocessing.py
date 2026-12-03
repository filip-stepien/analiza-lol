import numpy as np
import pytest

from lol_ml.preprocessing import (FEATURE_COLUMNS, build_features, clean_data, count_remaining_errors, detect_errors,
                                  prepare_dataset, split_dataset)


def swap_team_sides(frame):
    renamed = {column: ("red" + column[4:] if column.startswith("blue") else "blue" + column[3:])
               for column in frame.columns if column.startswith(("blue", "red"))}
    return frame.rename(columns=renamed)


def test_detects_out_of_range_and_missing_values(raw_sample):
    raw_sample.loc[0, "blueWardsPlaced"] = 250
    raw_sample.loc[1, "redKills"] = np.nan
    raw_sample.loc[2, "blueAvgLevel"] = 6.3

    invalid_cells, _ = detect_errors(raw_sample)

    assert invalid_cells.loc[0, "blueWardsPlaced"]
    assert invalid_cells.loc[1, "redKills"]
    assert invalid_cells.loc[2, "blueAvgLevel"]


def test_detects_inconsistent_records(raw_sample):
    raw_sample.loc[0, "blueGoldDiff"] += 1

    _, report = detect_errors(raw_sample)

    gold_rule = report[report["reguła"] == "blueGoldDiff != różnica złota"]
    assert gold_rule["liczba rekordów"].item() == 1


def test_median_cleaning_replaces_only_invalid_cells(raw_sample):
    raw_sample.loc[[0, 1], "blueWardsPlaced"] = 500
    valid_median = raw_sample.loc[2:, "blueWardsPlaced"].median()

    cleaned = clean_data(raw_sample, method="median")

    assert (cleaned.loc[[0, 1], "blueWardsPlaced"] == round(valid_median)).all()
    untouched = cleaned.drop(index=[0, 1])
    assert untouched.equals(raw_sample.drop(index=[0, 1]))


def test_random_cleaning_stays_within_quantile_range(raw_sample):
    raw_sample.loc[:9, "redWardsPlaced"] = 999
    lower, upper = raw_sample.loc[10:, "redWardsPlaced"].quantile([0.1, 0.9])

    cleaned = clean_data(raw_sample, method="random", seed=1)

    assert cleaned.loc[:9, "redWardsPlaced"].between(np.floor(lower), np.ceil(upper)).all()


def test_cleaned_full_dataset_has_no_errors(raw_games):
    assert count_remaining_errors(raw_games) > 0
    assert count_remaining_errors(clean_data(raw_games)) == 0


def test_unknown_cleaning_method_is_rejected(raw_sample):
    with pytest.raises(ValueError):
        clean_data(raw_sample, method="mode")


def test_features_are_antisymmetric_when_teams_swap(raw_sample):
    features = build_features(raw_sample)
    swapped_features = build_features(swap_team_sides(raw_sample))

    difference_columns = [column for column in FEATURE_COLUMNS if column.endswith("Diff")]
    np.testing.assert_allclose(swapped_features[difference_columns], -features[difference_columns])
    assert list(features.columns) == FEATURE_COLUMNS
    assert not features.isna().any().any()


def test_gold_difference_matches_dataset_column(raw_sample):
    features = build_features(raw_sample)
    np.testing.assert_array_equal(features["GoldDiff"], raw_sample["blueGoldDiff"])


def test_split_is_stratified_and_disjoint(raw_games):
    dataset = prepare_dataset(raw_games, test_size=0.2)

    assert len(dataset.features_test) == pytest.approx(0.2 * len(raw_games), abs=1)
    assert set(dataset.features_train.index).isdisjoint(dataset.features_test.index)
    assert dataset.target_train.mean() == pytest.approx(dataset.target_test.mean(), abs=0.005)


def test_split_is_reproducible(raw_sample):
    features, target = build_features(raw_sample), raw_sample["blueWins"]
    first, second = split_dataset(features, target, seed=3), split_dataset(features, target, seed=3)
    assert first.features_test.index.equals(second.features_test.index)
