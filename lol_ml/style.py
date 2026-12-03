"""Wspólny styl wykresów - zgodny z notebookiem analizy statystycznej."""
import matplotlib.pyplot as plt
from matplotlib.colors import LinearSegmentedColormap

BLUE = "#2a78d6"
RED = "#e34948"
NEUTRAL_GRAY = "#c3c2b7"
LIGHT_BLUE = "#86b6ef"
LIGHT_RED = "#f0a3a2"
BACKGROUND = "#fcfcfb"
TEXT_PRIMARY = "#0b0b0b"
TEXT_SECONDARY = "#52514e"
GRID_LINE = "#e1e0d9"

# Paleta kategoryczna dla porównania kilku modeli na jednym wykresie (stała kolejność,
# sprawdzona walidatorem pod kątem daltonizmu). Kontrast trzech ostatnich kolorów z tłem < 3:1,
# dlatego wykresy z tą paletą zawsze mają legendę, a wartości są też w tabeli.
MODEL_PALETTE = ["#257de0", "#f47230", "#00b894", "#f2a600"]

SEQUENTIAL_BLUE = LinearSegmentedColormap.from_list("seq_blue", ["#f0efec", "#84b9f3", "#2370cd", "#0e3d7e"])
DIVERGING_COLORMAP = LinearSegmentedColormap.from_list("red_gray_blue", [RED, "#f0efec", BLUE])


def apply_style():
    plt.rcParams.update({
        "figure.facecolor": BACKGROUND, "axes.facecolor": BACKGROUND, "savefig.facecolor": BACKGROUND,
        "axes.edgecolor": NEUTRAL_GRAY, "axes.labelcolor": TEXT_SECONDARY, "text.color": TEXT_PRIMARY,
        "xtick.color": TEXT_SECONDARY, "ytick.color": TEXT_SECONDARY,
        "axes.spines.top": False, "axes.spines.right": False,
        "axes.grid": True, "grid.color": GRID_LINE, "grid.linewidth": 0.6, "axes.axisbelow": True,
        "axes.titlesize": 12, "axes.titleweight": "bold", "axes.titlelocation": "left",
        "axes.unicode_minus": False,
        "lines.linewidth": 2, "legend.frameon": False, "figure.dpi": 110,
        "font.family": ["Segoe UI", "DejaVu Sans"],
    })
