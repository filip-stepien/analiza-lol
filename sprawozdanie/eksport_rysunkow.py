"""Eksport wykresów z notebooków do sprawozdanie/rysunki. Uruchomienie: uv run python sprawozdanie/eksport_rysunkow.py"""
import base64, json, pathlib, sys

root = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(__file__).resolve().parent.parent
out = root / "sprawozdanie" / "rysunki"
out.mkdir(parents=True, exist_ok=True)

MAPPING = {
    "analiza_lol.ipynb": {
        18: "s_korelacje_macierz", 19: "s_korelacje_z_wygrana", 23: "s_kolowe", 24: "s_slupkowe",
        25: "s_przewaga_zlota", 26: "s_cele_wygrane", 28: "s_szereg_czasowy", 30: "s_histogramy",
        31: "s_histogramy_wg_zwyciezcy", 33: "s_pudelkowe_wg_zwyciezcy", 34: "s_pudelkowe_druzyny",
        36: "s_wiolinowe", 37: "s_wiolinowe_smok", 39: "s_rozrzut_regresja", 40: "s_rozrzut_xp_zloto",
    },
    "analiza_eksploracyjna.ipynb": {
        6: "e_korelacje_cech", 13: "e_krzywa_uczenia", 19: "e_roc",
        20: "e_macierze_pomylek", 22: "e_dokladnosc_wg_zlota", 24: "e_waznosc_cech", 26: "e_drzewo",
    },
}

for notebook, cells in MAPPING.items():
    nb = json.load(open(root / notebook, encoding="utf-8"))
    for index, name in cells.items():
        images = [o["data"]["image/png"] for o in nb["cells"][index].get("outputs", []) if "image/png" in o.get("data", {})]
        assert len(images) == 1, (notebook, index, len(images))
        (out / f"{name}.png").write_bytes(base64.b64decode(images[0]))
        print("ok", name)
