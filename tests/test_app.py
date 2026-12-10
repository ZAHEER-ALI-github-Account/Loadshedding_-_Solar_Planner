"""End-to-end smoke tests for the Flask pages and APIs (no real data files are touched)."""

import datetime

import pytest

import app as powerplan


@pytest.fixture
def client():
    """A brand-new visitor (empty cookie jar) with history pinned to 2026-12-10."""
    powerplan.app.config["TESTING"] = True
    powerplan.app.config["HISTORY_END_DATE"] = datetime.date(2026, 12, 10)
    return powerplan.app.test_client()


def st(client):
    """Decode this visitor's state from their session cookie (fresh demo state if none yet)."""
    with client.session_transaction() as sess:
        data = sess.get(powerplan.SESSION_KEY)
    with powerplan.app.test_request_context():
        return powerplan.state_from_session(data) or powerplan.new_visitor_state()


PAGES = ["/", "/house", "/schedule", "/dashboard", "/compare", "/history", "/under-the-hood"]


@pytest.mark.parametrize("path", PAGES)
def test_every_page_renders(client, path):
    r = client.get(path)
    assert r.status_code == 200
    assert b"PowerPlan" in r.data


@pytest.mark.parametrize("hour", [0, 8, 9, 14, 20, 21, 23])
def test_pages_at_different_hours(client, hour):
    for path in ["/", "/dashboard", "/schedule", "/under-the-hood"]:
        assert client.get("%s?hour=%d" % (path, hour)).status_code == 200


def test_404_page(client):
    r = client.get("/nope")
    assert r.status_code == 404
    assert b"Power interrupted" in r.data


def test_apis(client):
    plan = client.get("/api/plan").get_json()
    assert len(plan["battery_percent"]) == 24
    cmp = client.get("/api/compare").get_json()
    assert len(cmp["smart_battery"]) == 24 and cmp["cut_hours"] == [8, 9, 14, 15, 20, 21]
    hist = client.get("/api/history").get_json()
    assert len(hist["dates"]) == 7


def test_add_room_appliance_then_undo(client):
    client.post("/house/room/add", data={"room": "Garage"})
    assert st(client)["house"].get_room("Garage") is not None
    client.post("/house/appliance/add", data={"room": "Garage", "name": "Lamp", "watts": "20",
                                              "priority": "3", "hours": "18-23", "icon": "💡"})
    assert st(client)["house"].get_appliance("Garage", "Lamp").wanted_hours == [(18, 23)]
    client.post("/undo")
    assert st(client)["house"].get_appliance("Garage", "Lamp") is None
    client.post("/undo")
    assert st(client)["house"].get_room("Garage") is None


def test_edit_and_delete_appliance(client):
    client.post("/house/appliance/edit", data={"room": "Kitchen", "old_name": "Fridge", "name": "Fridge",
                                               "watts": "200", "priority": "1", "hours": "0-24", "icon": "🧊"})
    assert st(client)["house"].get_appliance("Kitchen", "Fridge").watts == 200
    client.post("/house/appliance/delete", data={"room": "Kitchen", "old_name": "Fridge", "name": "Fridge"})
    assert st(client)["house"].get_appliance("Kitchen", "Fridge") is None
    client.post("/undo")
    assert st(client)["house"].get_appliance("Kitchen", "Fridge").watts == 200


def test_bad_input_is_friendly(client):
    r = client.post("/house/appliance/add", data={"room": "Kitchen", "name": "", "watts": "abc",
                                                  "priority": "9", "hours": "zz"}, follow_redirects=True)
    assert r.status_code == 200
    assert b"Hours must be numbers" in r.data or b"Use ranges like" in r.data
    r = client.post("/house/room/add", data={"room": "Kitchen"}, follow_redirects=True)
    assert b"already exists" in r.data
    r = client.post("/quick-start", data={"battery_wh": "-5"}, follow_redirects=True)
    assert b"between 100 and 100000" in r.data
    r = client.post("/schedule/settings", data={"battery_wh": "x"}, follow_redirects=True)
    assert b"must be a number" in r.data
    r = client.post("/schedule/toggle", json={"hour": 99})
    assert r.status_code == 400


def test_toggle_cut_and_undo(client):
    r = client.post("/schedule/toggle", json={"hour": 12})
    assert r.get_json()["cut"] is True
    assert (12, 13) in st(client)["settings"].cuts
    client.post("/undo")
    assert st(client)["settings"].cuts == [(8, 10), (14, 16), (20, 22)]


def test_settings_form_and_quick_start(client):
    form = {"battery_wh": "5000", "battery_start_percent": "50", "inverter_max_w": "3000",
            "solar_panel_w": "2000", "grid_charge_rate_w": "400", "unit_price_pkr": "55", "weather": "cloudy"}
    client.post("/schedule/settings", data=form)
    s = st(client)["settings"]
    assert s.battery_wh == 5000 and s.weather == "cloudy" and s.unit_price_pkr == 55
    client.post("/quick-start", data={"battery_wh": "3000"})
    assert st(client)["settings"].battery_wh == 3000


def test_history_navigation_and_search(client):
    r = client.get("/history?move=prev")
    assert b"2026-12-09" in r.data
    r = client.get("/history?date=2026-12-05")
    assert b"Found 2026-12-05 with binary search" in r.data
    r = client.get("/history?date=2020-01-01", follow_redirects=True)
    assert b"No saved day" in r.data


def test_empty_house_pages_do_not_crash(client):
    for name in list(st(client)["house"].room_names()):
        client.post("/house/room/delete", data={"room": name})
    client.post("/schedule/clear")
    for path in PAGES:
        assert client.get(path).status_code == 200
    r = client.get("/house")
    assert b"No rooms yet" in r.data
    client.post("/demo/load")
    assert st(client)["house"].appliance_count() == 14


def test_state_lives_in_the_cookie_not_the_server():
    """Two visitors never see each other's changes, and no file is written."""
    powerplan.app.config["HISTORY_END_DATE"] = datetime.date(2026, 12, 10)
    alice, bob = powerplan.app.test_client(), powerplan.app.test_client()
    alice.post("/house/room/add", data={"room": "Garage"})
    assert st(alice)["house"].get_room("Garage") is not None
    assert st(bob)["house"].get_room("Garage") is None
    assert not hasattr(powerplan, "STATE")


def test_history_cursor_is_remembered(client):
    client.get("/history?move=prev")
    client.get("/history?move=prev")
    r = client.get("/history")
    assert b"2026-12-08" in r.data
    assert st(client)["history"].current()["date"] == "2026-12-08"


def test_cookie_stays_small_after_many_changes(client):
    for i in range(30):
        client.post("/house/appliance/add", data={"room": "Kitchen", "name": "Gadget number %d" % i,
                                                  "watts": str(10 + i), "priority": "4", "hours": "1-3",
                                                  "icon": "🔌"})
        client.post("/demo/load")
    cookie = client.get_cookie("session")
    assert cookie is not None and len(cookie.value) < 4000
    assert st(client)["undo"].size() >= 1
