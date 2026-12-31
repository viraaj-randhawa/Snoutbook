"""The service's copy of the app's word filter (name_filter.py) must hold the
same words as the app's (comment_filter.dart) and refuse what it refuses."""

from __future__ import annotations

import json
import pathlib
import re

import pytest

from app.admin import name_filter
from app.admin.name_filter import is_blocked

REPO = pathlib.Path(__file__).resolve().parents[2]
DART = REPO / "app/lib/features/comments/application/comment_filter.dart"
CASES = json.loads((REPO / "tools/fixtures/word_filter_cases.json").read_text(encoding="utf-8"))


def _dart_list(name: str) -> tuple[str, ...]:
    body = re.search(rf"const {name} = <String>\[(.*?)\];", DART.read_text(), re.S)
    assert body, name
    return tuple(re.findall(r"'([^']*)'", body.group(1)))


@pytest.mark.parametrize(
    ("dart", "python"),
    [("_words", "_WORDS"), ("_fragments", "_FRAGMENTS"), ("_phrases", "_PHRASES")],
)
def test_the_lists_match_the_apps(dart: str, python: str) -> None:
    assert getattr(name_filter, python) == _dart_list(dart)


def _sql(function: str) -> str:
    """The function as the database runs it: from the newest migration that writes it."""
    start = f"create or replace function public.{function}("
    texts = [
        f.read_text(encoding="utf-8") for f in sorted((REPO / "supabase/migrations").glob("*.sql"))
    ]
    return [t for t in texts if start in t][-1].split(start)[1]


def _sql_list(name: str, function: str = "name_blocked") -> tuple[str, ...]:
    text = _sql(function)
    body = re.search(rf"{name} text\[\] := array\[(.*?)\];", text, re.S)
    assert body, name
    return tuple(re.findall(r"'([^']*)'", body.group(1)))


@pytest.mark.parametrize(
    ("sql", "python"),
    [("words", "_WORDS"), ("fragments", "_FRAGMENTS"), ("phrases", "_PHRASES")],
)
def test_the_display_name_filter_has_the_same_lists(sql: str, python: str) -> None:
    # name_blocked() in SQL (Duet L14) drops "randi", a real first name (Duet L13).
    assert _sql_list(sql) == tuple(w for w in getattr(name_filter, python) if w != "randi")


def test_the_username_check_has_the_same_latin_entries() -> None:
    words = [w for w in name_filter._WORDS if w.isascii() and w != "randi"]
    assert _sql_list("words", "username_problem") == tuple(words)
    # A username holds a phrase only run together.
    fragments = [f for f in name_filter._FRAGMENTS if f.isascii()]
    latin = [p for p in name_filter._PHRASES if p.isascii()]
    phrases = [p.replace(" ", "") for p in latin if " " in p]
    fragments += [p for p in phrases if p not in fragments + words]
    assert _sql_list("fragments", "username_problem") == tuple(fragments)
    # One of a single word is matched as written, so it has a list of its own there.
    assert _sql_list("exact", "username_problem") == tuple(p for p in latin if " " not in p)


def test_the_display_name_filter_has_the_same_leet_map() -> None:
    body = re.search(r"translate\(s, '([^']*)', '([^']*)'\)", _sql("_name_tokens"))
    assert body
    assert dict(zip(body.group(1), body.group(2), strict=True)) == name_filter._LEET


def test_the_leet_map_matches_the_apps() -> None:
    body = re.search(r"const _leet = <String, String>\{(.*?)\};", DART.read_text(), re.S)
    assert body
    pairs = dict(re.findall(r"r?'([^']*)':\s*'([^']*)'", body.group(1)))
    assert pairs == name_filter._LEET


@pytest.mark.parametrize(
    "name",
    [
        "Bitch",
        "b1tch",
        "f u c k",
        "Fuuuuck",
        "motherfucker",
        "Chutiya",
        "bhosdiwala",
        "हरामी",
        "लौड़ा",
        "kill yourself",
        "k y s",
        "Spic dog",
        # Comments still block it; display names allow it as a surname (name_blocked, L14).
        "Chutia",
    ],
)
def test_blocks_what_the_app_blocks(name: str) -> None:
    assert is_blocked(name)


@pytest.mark.parametrize(
    "name", ["Bruno", "Kaalu", "Sheru", "Moti", "Scunthorpe", "Ladoo", "Raja Babu", "भूरा", ""]
)
def test_lets_ordinary_names_through(name: str) -> None:
    assert not is_blocked(name)


# The cases every copy of the filter is run against. The app's run is
# app/test/comment_filter_test.dart, the database's test_supabase_word_filter.py.
@pytest.mark.parametrize("text", CASES["blocked"] + CASES["database_allows"])
def test_blocks_the_shared_cases(text: str) -> None:
    assert is_blocked(text)


@pytest.mark.parametrize("text", CASES["allowed"])
def test_lets_the_shared_ordinary_texts_through(text: str) -> None:
    assert not is_blocked(text)
