"""Moduł przetwarzania danych: wczytanie, walidacja, czyszczenie, budowa cech i podział na zbiory.

Reguły walidacji i czyszczenia są tymi samymi regułami, które opisano i uzasadniono
w notebooku analizy statystycznej (analiza_lol.ipynb, sekcje 1.2-1.3).
"""
from pathlib import Path
from typing import NamedTuple

import numpy as np
import pandas as pd
from sklearn.model_selection import train_test_split

DATASET_SLUG = "bobbyscience/league-of-legends-diamond-ranked-games-10-min"
DEFAULT_DATA_PATH = Path(__file__).resolve().parent.parent / "data" / "high_diamond_ranked_10min.csv"
RANDOM_SEED = 42
TARGET_COLUMN = "blueWins"

TEAM_SIDES = ("blue", "red")
GAME_MINUTES = 10
MAX_WARDS_PER_TEAM = 100
MAX_ASSISTERS_PER_KILL = 4
IMPUTATION_METHODS = ("mean", "median", "random")


# --- wczytanie ------------------------------------------------------------------------------------

def download_dataset_if_missing(data_path):
    data_path = Path(data_path)
    if data_path.exists():
        return
    import shutil
    import kagglehub
    download_directory = Path(kagglehub.dataset_download(DATASET_SLUG))
    data_path.parent.mkdir(exist_ok=True)
    shutil.copy(download_directory / data_path.name, data_path)


def load_raw_games(data_path=DEFAULT_DATA_PATH):
    download_dataset_if_missing(data_path)
    return pd.read_csv(data_path)


# --- walidacja ------------------------------------------------------------------------------------

def build_valid_ranges():
    valid_ranges = {}
    for side in TEAM_SIDES:
        valid_ranges.update({
            f"{side}WardsPlaced": (0, MAX_WARDS_PER_TEAM),
            f"{side}WardsDestroyed": (0, MAX_WARDS_PER_TEAM),
            f"{side}Kills": (0, 50),
            f"{side}Deaths": (0, 50),
            f"{side}Assists": (0, 200),
            f"{side}EliteMonsters": (0, 2),
            f"{side}TowersDestroyed": (0, 11),
            f"{side}TotalGold": (2500, 50000),
            f"{side}AvgLevel": (1, 18),
            f"{side}TotalExperience": (0, 50000),
            f"{side}TotalMinionsKilled": (0, 600),
            f"{side}TotalJungleMinionsKilled": (0, 300),
        })
    return valid_ranges


VALID_RANGES = build_valid_ranges()
BINARY_COLUMNS = [TARGET_COLUMN] + [f"{side}{stat}" for side in TEAM_SIDES
                                    for stat in ("FirstBlood", "Dragons", "Heralds")]
DERIVED_COLUMNS = [f"{side}{stat}" for side in TEAM_SIDES
                   for stat in ("GoldDiff", "ExperienceDiff", "CSPerMin", "GoldPerMin")]
BASE_COLUMNS = list(VALID_RANGES) + BINARY_COLUMNS
AVERAGE_LEVEL_COLUMNS = [f"{side}AvgLevel" for side in TEAM_SIDES]
INTEGER_COLUMNS = [column for column in BASE_COLUMNS if column not in AVERAGE_LEVEL_COLUMNS]


def find_consistency_violations(frame):
    violations = {
        "blueKills != redDeaths": frame.blueKills != frame.redDeaths,
        "redKills != blueDeaths": frame.redKills != frame.blueDeaths,
        "FirstBlood: blue + red != 1": frame.blueFirstBlood + frame.redFirstBlood != 1,
        "Smoki: blue + red > 1": frame.blueDragons + frame.redDragons > 1,
        "Herold: blue + red > 1": frame.blueHeralds + frame.redHeralds > 1,
        "blueGoldDiff != różnica złota": frame.blueGoldDiff != frame.blueTotalGold - frame.redTotalGold,
        "blueExperienceDiff != różnica XP":
            frame.blueExperienceDiff != frame.blueTotalExperience - frame.redTotalExperience,
        "redGoldDiff != -blueGoldDiff": frame.redGoldDiff != -frame.blueGoldDiff,
    }
    for side in TEAM_SIDES:
        kills = frame[f"{side}Kills"]
        violations[f"{side}EliteMonsters != Dragons + Heralds"] = (
            frame[f"{side}EliteMonsters"] != frame[f"{side}Dragons"] + frame[f"{side}Heralds"])
        violations[f"{side}CSPerMin != TotalMinionsKilled / 10"] = ~np.isclose(
            frame[f"{side}CSPerMin"], frame[f"{side}TotalMinionsKilled"] / GAME_MINUTES)
        violations[f"{side}GoldPerMin != TotalGold / 10"] = ~np.isclose(
            frame[f"{side}GoldPerMin"], frame[f"{side}TotalGold"] / GAME_MINUTES)
        violations[f"{side}Assists > 4 * Kills"] = frame[f"{side}Assists"] > MAX_ASSISTERS_PER_KILL * kills
        violations[f"{side}FirstBlood przy 0 zabójstw"] = (frame[f"{side}FirstBlood"] == 1) & (kills == 0)

    rows_without_missing_values = frame[BASE_COLUMNS + DERIVED_COLUMNS].notna().all(axis=1)
    return {rule: violated & rows_without_missing_values for rule, violated in violations.items()}


def is_multiple_of_one_fifth(values):
    return np.isclose(values * 5, np.round(values * 5))


def find_invalid_cells(frame):
    checks = {}
    for column in BASE_COLUMNS:
        checks[("brak wartości (NaN)", column)] = frame[column].isna()
    for column, (lowest_allowed, highest_allowed) in VALID_RANGES.items():
        out_of_range = (frame[column] < lowest_allowed) | (frame[column] > highest_allowed)
        checks[(f"poza zakresem [{lowest_allowed}, {highest_allowed}]", column)] = out_of_range
    for column in BINARY_COLUMNS:
        checks[("wartość spoza {0, 1}", column)] = frame[column].notna() & ~frame[column].isin([0, 1])
    for column in INTEGER_COLUMNS:
        checks[("wartość niecałkowita", column)] = frame[column].notna() & (frame[column] % 1 != 0)
    for column in AVERAGE_LEVEL_COLUMNS:
        not_multiple = frame[column].notna() & ~is_multiple_of_one_fifth(frame[column])
        checks[("AvgLevel nie jest wielokrotnością 0.2", column)] = not_multiple
    return checks


def detect_errors(frame):
    """Zwraca (maska błędnych komórek, raport reguł z liczbą naruszających je rekordów)."""
    cell_checks = find_invalid_cells(frame)
    row_checks = find_consistency_violations(frame) | {"duplikat gameId": frame["gameId"].duplicated()}

    invalid_cells = pd.DataFrame(False, index=frame.index, columns=BASE_COLUMNS)
    for (rule, column), violated in cell_checks.items():
        invalid_cells[column] |= violated

    report_rows = [{"reguła": rule, "kolumna": column, "liczba rekordów": int(violated.sum())}
                   for (rule, column), violated in cell_checks.items()]
    report_rows += [{"reguła": rule, "kolumna": "-", "liczba rekordów": int(violated.sum())}
                    for rule, violated in row_checks.items()]
    return invalid_cells, pd.DataFrame(report_rows)


# --- czyszczenie ----------------------------------------------------------------------------------

def compute_imputation_values(valid_values, missing_count, method, random_generator):
    if method == "mean":
        return np.full(missing_count, valid_values.mean())
    if method == "median":
        return np.full(missing_count, valid_values.median())
    lower_bound, upper_bound = valid_values.quantile([0.1, 0.9])
    return random_generator.uniform(lower_bound, upper_bound, size=missing_count)


def round_to_column_precision(values, column):
    if column in INTEGER_COLUMNS:
        return np.round(values)
    if column in AVERAGE_LEVEL_COLUMNS:
        return np.round(values * 5) / 5
    return values


def clean_data(frame, method="median", seed=RANDOM_SEED):
    """Zastępuje błędne lub brakujące komórki średnią, medianą albo losową wartością z [q0.1, q0.9]."""
    if method not in IMPUTATION_METHODS:
        raise ValueError(f"method must be one of {IMPUTATION_METHODS}")
    random_generator = np.random.default_rng(seed)
    invalid_cells, _ = detect_errors(frame)
    cleaned = frame.copy()
    for column in invalid_cells.columns[invalid_cells.any()]:
        is_invalid = invalid_cells[column]
        valid_values = frame.loc[~is_invalid, column]
        new_values = compute_imputation_values(valid_values, int(is_invalid.sum()), method, random_generator)
        rounded_values = round_to_column_precision(new_values, column)
        cleaned.loc[is_invalid, column] = rounded_values.astype(frame[column].dtype)
    return cleaned


def count_remaining_errors(frame):
    invalid_cells, error_report = detect_errors(frame)
    return int(invalid_cells.to_numpy().sum()) + int(error_report["liczba rekordów"].sum())


# --- cechy ----------------------------------------------------------------------------------------

# Cechy modelu to różnice "niebiescy - czerwoni". Usuwa to redundancję zbioru (Deaths = zabójstwa
# rywali, GoldPerMin = TotalGold / 10, EliteMonsters = Dragons + Heralds, red*Diff = -blue*Diff),
# a model patrzy na przewagę, która - jak pokazała analiza statystyczna - decyduje o wyniku.
DIFFERENCE_STATS = {
    "GoldDiff": "TotalGold",
    "ExperienceDiff": "TotalExperience",
    "KillsDiff": "Kills",
    "AssistsDiff": "Assists",
    "AvgLevelDiff": "AvgLevel",
    "MinionsDiff": "TotalMinionsKilled",
    "JungleMinionsDiff": "TotalJungleMinionsKilled",
    "WardsPlacedDiff": "WardsPlaced",
    "WardsDestroyedDiff": "WardsDestroyed",
    "TowersDiff": "TowersDestroyed",
    "DragonsDiff": "Dragons",
    "HeraldsDiff": "Heralds",
}
FEATURE_COLUMNS = list(DIFFERENCE_STATS) + ["FirstBlood"]
FEATURE_DESCRIPTIONS = {
    "GoldDiff": "różnica złota",
    "ExperienceDiff": "różnica doświadczenia",
    "KillsDiff": "różnica zabójstw",
    "AssistsDiff": "różnica asyst",
    "AvgLevelDiff": "różnica średniego poziomu",
    "MinionsDiff": "różnica zabitych stworów",
    "JungleMinionsDiff": "różnica potworów w dżungli",
    "WardsPlacedDiff": "różnica postawionych wardów",
    "WardsDestroyedDiff": "różnica zniszczonych wardów",
    "TowersDiff": "różnica zniszczonych wież",
    "DragonsDiff": "smok (+1 niebiescy, -1 czerwoni)",
    "HeraldsDiff": "Herold (+1 niebiescy, -1 czerwoni)",
    "FirstBlood": "pierwsza krew niebieskich (0/1)",
}


def build_features(frame):
    features = pd.DataFrame(index=frame.index)
    for feature, stat in DIFFERENCE_STATS.items():
        features[feature] = frame[f"blue{stat}"] - frame[f"red{stat}"]
    features["FirstBlood"] = frame["blueFirstBlood"]
    return features[FEATURE_COLUMNS].astype(float)


# --- podział na zbiory ----------------------------------------------------------------------------

class Dataset(NamedTuple):
    features_train: pd.DataFrame
    features_test: pd.DataFrame
    target_train: pd.Series
    target_test: pd.Series


def split_dataset(features, target, test_size=0.2, seed=RANDOM_SEED):
    """Podział warstwowy (stratified) - proporcja wygranych w obu zbiorach jest taka sama."""
    parts = train_test_split(features, target, test_size=test_size, random_state=seed, stratify=target)
    return Dataset(*parts)


def prepare_dataset(raw_games, test_size=0.2, imputation_method="median", seed=RANDOM_SEED):
    """Cały proces przetwarzania: czyszczenie -> cechy -> podział na zbiór uczący i testowy."""
    games = clean_data(raw_games, method=imputation_method, seed=seed)
    return split_dataset(build_features(games), games[TARGET_COLUMN], test_size=test_size, seed=seed)
