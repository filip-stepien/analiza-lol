import pytest

from lol_ml.preprocessing import clean_data, load_raw_games


@pytest.fixture(scope="session")
def raw_games():
    return load_raw_games()


@pytest.fixture(scope="session")
def clean_games(raw_games):
    return clean_data(raw_games)


@pytest.fixture
def raw_sample(clean_games):
    """Mała kopia poprawnych danych - testy wprowadzają do niej znane błędy."""
    return clean_games.sample(300, random_state=0).reset_index(drop=True)
