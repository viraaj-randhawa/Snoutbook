import time

import waitlist_notify as w
from waitlist_notify import compose, due, layout

PAGE = "https://play.google.com/console/x?tab=testers&a=1"


def row(i: int, email: str = "a@example.com", source: str | None = "ig") -> dict:
    return {"id": i, "email": email, "source": source, "created_at": "2026-12-17T11:56:54.925918+00:00"}


def at(hour: int) -> float:
    t = time.localtime()
    return time.mktime((t.tm_year, t.tm_mon, t.tm_mday, hour, 30, 0, 0, 0, -1))


def test_one_sign_up_has_the_address_and_the_link() -> None:
    m = compose([row(1)], 1, PAGE)
    assert m.subject == "1 new Android tester to add"
    for out in (layout.html(m), layout.text(m)):
        assert "a@example.com" in out and "17 Dec, 17:26, from ig" in out
    assert PAGE in layout.text(m) and PAGE.replace("&", "&amp;") in layout.html(m)


def test_several_go_in_one_email() -> None:
    m = compose([row(1), row(2, "b@example.com", None)], 7, PAGE)
    assert m.subject == "2 new Android testers to add" and "7 people" in " ".join(layout.text(m).split())
    assert "b@example.com" in layout.html(m) and "from direct" in layout.html(m)


def test_an_address_cannot_add_html_or_reach_the_subject() -> None:
    m = compose([row(1, "<img/src=x>@example.com")], 1, PAGE)
    assert "<img/src=x>" not in layout.html(m) and "@" not in m.subject


def test_quiet_hours() -> None:
    assert not any(due(at(h), {}) for h in (23, 3, 7))
    assert all(due(at(h), {}) for h in (8, 12, 22))


def test_a_busy_day_slows_to_one_an_hour() -> None:
    now = at(12)
    day = time.strftime("%Y-%m-%d", time.localtime(now))
    full = {"day": day, "sent": w.BURST, "last": now - 60}
    assert not due(now, full)
    assert due(now, full | {"last": now - 3600})
    assert due(now, full | {"day": "2020-01-01"})


def test_a_failed_send_keeps_the_place(monkeypatch, tmp_path, capsys) -> None:  # noqa: ANN001
    (tmp_path / "c").write_text('{"to": "in@example.com", "testers_url": "https://x"}')
    for k in ("service-key", "resend-key"):
        (tmp_path / k).write_text("SECRET")
    monkeypatch.setattr(w, "CONFIG", tmp_path / "c")
    monkeypatch.setattr(w, "KEYS", tmp_path)
    monkeypatch.setattr(w, "STATE", tmp_path / "s" / "state.json")
    monkeypatch.setattr(w.time, "time", lambda: at(12))
    monkeypatch.setattr(w, "fetch", lambda key, after: ([row(5)], 1) if after < 5 else ([], 0))

    def broken(*a: object) -> None:
        raise OSError("a@example.com SECRET")

    monkeypatch.setattr(w, "send", broken)
    assert w.main([]) == 1 and not w.STATE.exists()
    err = capsys.readouterr()
    assert "@" not in err.err + err.out and "SECRET" not in err.err + err.out
    sent: list[tuple] = []
    monkeypatch.setattr(w, "send", lambda *a: sent.append(a))
    assert w.main([]) == 0 and w.main([]) == 0
    assert len(sent) == 1 and sent[0][1] == "in@example.com" and sent[0][3] == "waitlist-new-5-5"
