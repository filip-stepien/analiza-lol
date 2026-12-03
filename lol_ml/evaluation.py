"""Moduł testowania i wizualizacji wyników modeli."""
import numpy as np
import pandas as pd
import seaborn as sns
from scipy import stats
from sklearn.inspection import permutation_importance
from sklearn.metrics import (accuracy_score, confusion_matrix, f1_score, precision_score, recall_score,
                             roc_auc_score, roc_curve)
from sklearn.model_selection import StratifiedKFold, learning_curve

from lol_ml.preprocessing import FEATURE_DESCRIPTIONS, RANDOM_SEED
from lol_ml.style import (BLUE, LIGHT_BLUE, LIGHT_RED, MODEL_PALETTE, NEUTRAL_GRAY, RED, SEQUENTIAL_BLUE,
                          TEXT_SECONDARY)

GOLD_LEAD_EDGES = [-np.inf, -3000, -1000, 1000, 3000, np.inf]
GOLD_LEAD_LABELS = ["Czerwoni 3k+", "Czerwoni 1-3k", "Wyrównana (do 1k)", "Niebiescy 1-3k", "Niebiescy 3k+"]
GOLD_LEAD_COLORS = [RED, LIGHT_RED, NEUTRAL_GRAY, LIGHT_BLUE, BLUE]
CLASS_LABELS = ["wygrali czerwoni", "wygrali niebiescy"]


# --- miary jakości --------------------------------------------------------------------------------

def compute_classification_metrics(target_true, predicted_class, blue_win_probability):
    return {
        "dokładność": accuracy_score(target_true, predicted_class),
        "precyzja": precision_score(target_true, predicted_class, zero_division=0),
        "czułość": recall_score(target_true, predicted_class, zero_division=0),
        "F1": f1_score(target_true, predicted_class, zero_division=0),
        "ROC AUC": roc_auc_score(target_true, blue_win_probability),
    }


def format_params(params):
    return ", ".join(f"{name}={value}" for name, value in params.items()) or "-"


def evaluate_models(trained_models, features_test, target_test):
    """Tabela wyników: dokładność z walidacji krzyżowej (zbiór uczący) i miary na zbiorze testowym."""
    rows = []
    for name, trained in trained_models.items():
        predicted_class = trained.pipeline.predict(features_test)
        blue_win_probability = trained.pipeline.predict_proba(features_test)[:, 1]
        rows.append({
            "model": name,
            "CV dokładność": trained.cv_accuracy.mean(),
            "CV odch. std": trained.cv_accuracy.std(ddof=1),
            **compute_classification_metrics(target_test, predicted_class, blue_win_probability),
            "czas uczenia [s]": trained.training_seconds,
            "najlepsze hiperparametry": format_params(trained.best_params),
        })
    return pd.DataFrame(rows).set_index("model")


def accuracy_confidence_interval(correct_count, total_count, confidence=0.95):
    """Przedział ufności Wilsona dla dokładności (proporcji poprawnych predykcji)."""
    interval = stats.binomtest(correct_count, total_count).proportion_ci(confidence, method="wilson")
    return interval.low, interval.high


def mcnemar_test(target_true, predicted_a, predicted_b):
    """Dokładny test McNemara: czy dwa modele mylą się istotnie różnie często na tych samych meczach.

    Zwraca (liczba meczów, gdzie tylko A ma rację, liczba meczów, gdzie tylko B ma rację, p-value).
    """
    correct_a = np.asarray(predicted_a) == np.asarray(target_true)
    correct_b = np.asarray(predicted_b) == np.asarray(target_true)
    only_a = int((correct_a & ~correct_b).sum())
    only_b = int((~correct_a & correct_b).sum())
    if only_a + only_b == 0:
        return only_a, only_b, 1.0
    return only_a, only_b, stats.binomtest(only_a, only_a + only_b, 0.5).pvalue


def accuracy_by_gold_lead(pipeline, features_test, target_test):
    groups = pd.cut(features_test["GoldDiff"], bins=GOLD_LEAD_EDGES, labels=GOLD_LEAD_LABELS, right=False)
    is_correct = pipeline.predict(features_test) == np.asarray(target_test)
    table = pd.DataFrame({"przewaga złota": groups, "trafione": is_correct})
    return table.groupby("przewaga złota", observed=False)["trafione"].agg(
        liczba_meczów="size", dokładność="mean")


def compute_permutation_importance(pipeline, features_test, target_test, repeats=20, seed=RANDOM_SEED):
    """Ważność cechy = spadek dokładności po losowym przemieszaniu jej wartości w zbiorze testowym."""
    result = permutation_importance(pipeline, features_test, target_test, scoring="accuracy",
                                    n_repeats=repeats, random_state=seed, n_jobs=-1)
    importance = pd.DataFrame({"spadek dokładności": result.importances_mean, "odch. std": result.importances_std},
                              index=features_test.columns)
    return importance.sort_values("spadek dokładności", ascending=False)


def compute_learning_curve(pipeline, features, target, seed=RANDOM_SEED):
    folds = StratifiedKFold(n_splits=5, shuffle=True, random_state=seed)
    sizes, train_scores, validation_scores = learning_curve(
        pipeline, features, target, train_sizes=np.linspace(0.05, 1.0, 10), cv=folds,
        scoring="accuracy", n_jobs=-1, shuffle=True, random_state=seed)
    return pd.DataFrame({"liczba meczów uczących": sizes,
                         "uczący": train_scores.mean(axis=1), "walidacyjny": validation_scores.mean(axis=1),
                         "walidacyjny std": validation_scores.std(axis=1)})


def get_logistic_coefficients(pipeline, feature_names):
    coefficients = pipeline.named_steps["model"].coef_[0]
    return pd.Series(coefficients, index=feature_names).sort_values()


# --- wykresy --------------------------------------------------------------------------------------

def describe_feature(feature):
    return f"{feature} ({FEATURE_DESCRIPTIONS[feature]})" if feature in FEATURE_DESCRIPTIONS else feature


def plot_roc_curves(axis, trained_models, features_test, target_test):
    for color, (name, trained) in zip(MODEL_PALETTE, trained_models.items()):
        probability = trained.pipeline.predict_proba(features_test)[:, 1]
        false_positive_rate, true_positive_rate, _ = roc_curve(target_test, probability)
        auc = roc_auc_score(target_test, probability)
        axis.plot(false_positive_rate, true_positive_rate, color=color, label=f"{name} (AUC = {auc:.3f})")
    axis.plot([0, 1], [0, 1], color=NEUTRAL_GRAY, linestyle="--", linewidth=1.5, label="losowe zgadywanie")
    axis.set_xlabel("odsetek fałszywie pozytywnych (1 - swoistość)")
    axis.set_ylabel("odsetek prawdziwie pozytywnych (czułość)")
    axis.set_aspect("equal")
    axis.legend(loc="lower right", fontsize=9)


def plot_confusion_matrix(axis, target_true, predicted_class, title):
    matrix = confusion_matrix(target_true, predicted_class)
    shares = matrix / matrix.sum()
    annotations = [[f"{count}\n({share:.1%})" for count, share in zip(row, share_row)]
                   for row, share_row in zip(matrix, shares)]
    # Wspólna skala (0 - połowa meczów) dla wszystkich macierzy: ten sam odcień = ta sama liczba meczów.
    sns.heatmap(matrix, annot=annotations, fmt="", cmap=SEQUENTIAL_BLUE, cbar=False, square=True,
                vmin=0, vmax=matrix.sum() / 2, linewidths=2, linecolor="white", annot_kws={"fontsize": 10},
                ax=axis, xticklabels=CLASS_LABELS, yticklabels=CLASS_LABELS)
    axis.tick_params(axis="y", labelrotation=0)
    axis.set_title(title, fontsize=10)
    axis.set_xlabel("przewidywanie")
    axis.set_ylabel("rzeczywistość")


def plot_permutation_importance(axis, importance):
    ordered = importance.iloc[::-1]
    axis.barh([describe_feature(feature) for feature in ordered.index], ordered["spadek dokładności"],
              xerr=ordered["odch. std"], color=BLUE, height=0.65, error_kw={"ecolor": TEXT_SECONDARY, "lw": 1})
    axis.axvline(0, color=TEXT_SECONDARY, linewidth=1)
    axis.set_xlabel("spadek dokładności po przemieszaniu cechy")
    axis.xaxis.set_major_formatter(lambda value, _: f"{value:.1%}")
    axis.grid(axis="y", visible=False)


def plot_signed_coefficients(axis, coefficients):
    """Słupki ze znakiem: niebieskie zwiększają szansę wygranej niebieskich, czerwone - czerwonych."""
    colors = [BLUE if value > 0 else RED for value in coefficients]
    axis.barh([describe_feature(feature) for feature in coefficients.index], coefficients.values,
              color=colors, height=0.65)
    for position, value in enumerate(coefficients.values):
        offset = 0.02 if value >= 0 else -0.02
        axis.text(value + offset, position, f"{value:+.2f}", va="center", ha="left" if value >= 0 else "right",
                  fontsize=9, color=TEXT_SECONDARY)
    axis.axvline(0, color=TEXT_SECONDARY, linewidth=1)
    axis.margins(x=0.1)
    axis.set_xlabel("współczynnik (cechy standaryzowane)")
    axis.grid(axis="y", visible=False)


def plot_accuracy_by_gold_lead(axis, table, overall_accuracy):
    bars = axis.bar(table.index.astype(str), table["dokładność"], color=GOLD_LEAD_COLORS, width=0.65)
    axis.bar_label(bars, labels=[f"{accuracy:.0%}\n(n={count})" for accuracy, count
                                 in zip(table["dokładność"], table["liczba_meczów"])],
                   padding=2, fontsize=9, color=TEXT_SECONDARY)
    axis.axhline(overall_accuracy, color=TEXT_SECONDARY, linestyle="--", linewidth=1.2,
                 label=f"dokładność na całym zbiorze testowym ({overall_accuracy:.1%})")
    axis.legend(loc="upper center")
    axis.set_ylim(0, 1.18)
    axis.yaxis.set_major_formatter(lambda value, _: f"{value:.0%}")
    axis.set_ylabel("dokładność modelu")
    axis.set_xlabel("przewaga złota po 10 minutach")
    axis.grid(axis="x", visible=False)


def plot_learning_curve(axis, curve):
    sizes = curve["liczba meczów uczących"]
    for column, color in (("uczący", MODEL_PALETTE[1]), ("walidacyjny", MODEL_PALETTE[0])):
        axis.plot(sizes, curve[column], color=color, marker="o", markersize=5, label=f"zbiór {column}")
        axis.text(sizes.iloc[-1] * 1.01, curve[column].iloc[-1], column, va="center", fontsize=9,
                  color=TEXT_SECONDARY)
    axis.set_xlabel("liczba meczów w zbiorze uczącym")
    axis.set_ylabel("dokładność")
    axis.yaxis.set_major_formatter(lambda value, _: f"{value:.0%}")
    axis.legend(loc="lower right")
