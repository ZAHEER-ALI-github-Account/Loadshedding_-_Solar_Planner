# ⚡ PowerPlan — Smart Load-Shedding & Solar Planner

[![Live on Vercel](https://img.shields.io/badge/Live%20on-Vercel-000000?style=for-the-badge&logo=vercel&logoColor=white)](https://powerplan-two.vercel.app)

**🌐 Live Demo: [powerplan-two.vercel.app](https://powerplan-two.vercel.app)**

**▶ Run it on your own PC:** download the ZIP, extract it, and double-click **`run.bat`** (Windows)
or run `bash run.sh` (macOS/Linux). It sets everything up and opens the app in your browser.
Step-by-step help and fixes for common problems: **[HOW_TO_RUN.txt](HOW_TO_RUN.txt)**.

> *"It turns your load-shedding schedule, battery and appliances into a smart 24-hour power plan, and warns you before the battery dies."*

PowerPlan plans which home appliances should run during load-shedding so that the
essentials (fridge, fans, Wi-Fi router, lights) never stop and the UPS/solar battery is never wasted.
It compares a **smart plan** (priorities, shared battery budget, staggered restart) with a
**normal plan** (run everything until the battery dies) and shows the difference.

It is a 3rd-semester **Data Structures** project: every data structure in `ds/` is written
by hand as our own Python class. No `deque`, `heapq`, `queue.Queue` or `bisect`.

![Landing page](docs/screenshots/landing.png)

---

## Screenshots

| Dashboard | Compare |
|---|---|
| ![Dashboard](docs/screenshots/dashboard.png) | ![Compare](docs/screenshots/compare.png) |
| **Schedule (24-hour ring)** | **Under the Hood** |
| ![Schedule](docs/screenshots/schedule.png) | ![Under the hood](docs/screenshots/under-the-hood.png) |
| **House** | **History** |
| ![House](docs/screenshots/house.png) | ![History](docs/screenshots/history.png) |

---

## Install & run

Don't want to install anything? **Just open the live demo: [powerplan-two.vercel.app](https://powerplan-two.vercel.app)**
(each visitor gets their own copy of the demo house).

To run it on your own computer you need **Python 3.10+**. Everything works offline: Chart.js and the Poppins font are stored in `static/`.

```powershell
# Windows (PowerShell)
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py
```

```bash
# macOS / Linux
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python app.py
```

Open **http://127.0.0.1:5000**.

| Command | What it does |
|---|---|
| `python app.py` | Starts the web app |
| `pytest` | Runs all 168 tests |
| `python demo.py models` | Prints the house tree and the 24-hour ring in the console |
| `python demo.py plan` | Prints both plans hour by hour plus the comparison |

**Tips**
- Add `?hour=20` to any page URL (e.g. `/dashboard?hour=20`) to pretend it is 8 PM. Handy in the viva.
- *House → Load demo house* resets to the sample home (it can be undone).
- Your house, settings, undo steps and history are kept in your browser's signed session cookie
  (nothing is written to the server). Clear the site's cookies to start again from the demo house.

---

## Folder structure

```
├── app.py                  Flask routes + JSON APIs (/api/plan, /api/compare, /api/history)
├── demo.py                 Console demos (models / plan)
├── ds/                     OUR data structures (hand-written)
│   ├── node.py             Node, DNode, TreeNode
│   ├── stack.py            Stack (linked)                 → Undo
│   ├── queue.py            Queue (head + tail)            → startup queue
│   ├── singly_linked_list.py                              → event log
│   ├── doubly_linked_list.py                              → history (prev/next day)
│   ├── circular_linked_list.py                            → 24 hourly slots
│   ├── priority_queue.py   sorted singly linked list      → who runs during a cut
│   ├── tree.py             general tree                   → House → Room → Appliance
│   └── binary_search.py    binary_search, next_greater    → next cut, find a day
├── core/                   Project logic built on ds/
│   ├── appliance.py  house.py  settings.py  schedule.py  solar.py
│   ├── planner.py          smart plan, normal plan, comparison
│   ├── bill.py  history.py  undo.py  storage.py
├── data/                   sample_house.json (the demo house every new visitor starts with)
├── templates/              Jinja pages (base, landing, house, schedule, dashboard, compare, history, under_the_hood)
├── static/                 css/theme.css, js/app.js, js/chart.min.js, fonts/
├── tests/                  pytest suite (DS, core, planner, web pages)
├── theme/                  design reference images
└── docs/                   design-notes, data-structures, viva-questions, report-outline, screenshots
```

---

## How the smart plan works (one paragraph)

The day is a **circular linked list** of 24 hour-nodes. The planner walks it once. In a
**grid hour** everything runs and the battery charges. In a **cut hour** it walks forward
in the ring to count how many cut hours are left (`r`), gives itself a budget of
`solar + battery / r` watts (capped by the inverter), puts every wanted appliance into a
**priority queue** (Essential → Luxury, then lower watts) and switches them on one by one
while they fit. When the grid returns, appliances leave a **startup queue** 30 s apart, so
there is no surge. Warnings go into a **singly linked list**, changes go onto an **undo
stack**, past days live in a **doubly linked list**, and "when is the next cut?" is a
**binary search** on the sorted cut start times.

On the demo house, the **normal plan's battery dies at 9:36 PM**, while the **smart plan keeps
every essential running all day** (+1.6 essential hours). On the cloudy sample day the gain is 11.4 hours.

---

## 3-minute demo script

| Time | Page | Say / do |
|---|---|---|
| 0:00 | **Landing** (`/`) | "Load-shedding cuts power several times a day, and a UPS battery usually dies at the worst moment. PowerPlan plans the day for you." Point at the floating cards: battery %, next cut, an appliance paused to save power. |
| 0:25 | **House** (`/house`) | "The house is a **general tree**: House → rooms → appliances. Room watts are a recursive sum." Add a *Laptop 60 W* to the Lounge, then click **Undo**: "That's our **stack**, last in, first out." |
| 0:55 | **Schedule** (`/schedule`) | "The day is a **circular linked list**: 23:00 links back to 00:00." Click an hour to add a cut, then Undo. Point at the *Next cut* chip: "found with **binary search** on the sorted cut times." |
| 1:25 | **Dashboard** (`/dashboard?hour=20`) | "At 8 PM we're on battery. The timeline shows grid, solar, battery and off. The water pump is **paused** to save battery for the next cut hour. When power returns, the **startup queue** restarts appliances 30 seconds apart." |
| 2:00 | **Under the Hood** (`/under-the-hood?hour=20`) | "These boxes are the live objects: the tree, the ring with a moving pointer, the **priority queue** in serving order, the queue, the stack, the binary search steps, and the linked lists. Each card shows its Big-O." |
| 2:35 | **Compare** (`/compare`) | Finish here: "Same house, same battery. The normal plan's battery dies at **9:36 PM**. The smart plan never runs out and keeps the fridge, fans and router on **1.6 hours longer**, with no startup surge. On a cloudy day (History page) the gain is over 11 hours." |

---

## Tests

```bash
pytest            # 165 tests
```

- `test_stack / test_queue / test_linked_lists / test_priority_queue / test_tree / test_binary_search`: every DS method, including empty-structure edge cases
- `test_house / test_schedule / test_undo`: core models
- `test_planner`: essentials served first, battery never below 0, smart ≥ normal for essential hours, startup-queue order, history search
- `test_app`: every page renders, forms validate bad input, undo works end to end
- `test_no_banned_builtins`: `ds/` and `core/` never import `heapq`, `bisect`, `collections` or `queue`

---

## Deploying on Vercel

The app is ready for Vercel's Python runtime (Flask is detected from `app.py`'s `app` object):

- No files are written and nothing is kept in server memory: every visitor's data is in a signed session cookie.
- Set a `SECRET_KEY` environment variable in the Vercel project (any long random string). Locally a
  development-only fallback is used, so `python app.py` still works with no setup.
- Python version: `.python-version` (3.12). Dependencies: `requirements.txt`.
