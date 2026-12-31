"""name_blocked, place_blocked and username_problem in the database against the cases every
copy of the word filter shares (tools/fixtures/word_filter_cases.json). Skipped without
SB_TEST_DSN."""

from __future__ import annotations

import json
import os
import pathlib
import re

import pytest

DSN = os.environ.get("SB_TEST_DSN", "")
pytestmark = pytest.mark.skipif(not DSN, reason="SB_TEST_DSN not set")

REPO = pathlib.Path(__file__).resolve().parents[2]
CASES = json.loads((REPO / "tools/fixtures/word_filter_cases.json").read_text(encoding="utf-8"))


def blocked(function: str, texts: list[str]) -> set[str]:
    import psycopg

    with psycopg.connect(DSN) as c:
        # As a person saving a name or a dog, who runs both functions.
        c.execute("set local role authenticated")
        rows = c.execute(
            f"select t from unnest(%s::text[]) t where public.{function}(t)", (texts,)
        ).fetchall()
    return {r[0] for r in rows}


def test_name_blocked_refuses_the_shared_cases() -> None:
    assert blocked("name_blocked", CASES["blocked"]) == set(CASES["blocked"])


def test_name_blocked_lets_ordinary_texts_through() -> None:
    assert blocked("name_blocked", CASES["allowed"] + CASES["database_allows"]) == set()


def test_place_blocked() -> None:
    assert blocked("place_blocked", CASES["places_blocked"]) == set(CASES["places_blocked"])
    assert blocked("place_blocked", CASES["places_allowed"]) == set()


def test_username_problem() -> None:
    import psycopg

    def problems(key: str) -> set[str | None]:
        names = [t for t in CASES[key] if re.fullmatch("[A-Za-z][A-Za-z_.]{1,18}[A-Za-z_]", t)]
        assert names
        with psycopg.connect(DSN) as c:
            rows = c.execute(
                "select distinct public.username_problem(t) from unnest(%s::text[]) t", (names,)
            ).fetchall()
        return {r[0] for r in rows}

    assert problems("blocked") == {"reserved"}
    assert problems("allowed") == {None}
