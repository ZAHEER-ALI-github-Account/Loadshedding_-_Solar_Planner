#!/usr/bin/env bash
# PowerPlan launcher for macOS / Linux.
# Run it with:   bash run.sh      (or ./run.sh after: chmod +x run.sh)
# 1. checks Python 3.10+  2. makes .venv (first time only)
# 3. installs requirements (first time only)  4. starts the app and opens the browser

# Always work inside the folder this file is in (spaces are fine).
cd "$(dirname "$0")" || exit 1

fail() {
  echo
  echo "  $1"
  echo
  read -r -p "  Press Enter to close..." _ || true
  exit 1
}

echo
echo " =========================================================="
echo "    PowerPlan - Smart Load-Shedding and Solar Planner"
echo " =========================================================="
echo

# ---------- Step 1: find Python 3.10 or newer ----------
echo " [1/4] Checking Python..."
PY=""
for candidate in python3 python; do
  if command -v "$candidate" >/dev/null 2>&1 &&
     "$candidate" -c "import sys; sys.exit(0 if sys.version_info >= (3, 10) else 1)" >/dev/null 2>&1; then
    PY="$candidate"
    break
  fi
done
if [ -z "$PY" ]; then
  echo
  echo "  ----------------------------------------------------------"
  echo "   Python 3.10 or newer was NOT found on this computer."
  echo "   Download it from:  https://www.python.org/downloads/"
  echo "   (Windows installer: tick \"Add Python to PATH\".)"
  echo "   Linux: sudo apt install python3 python3-venv"
  echo "  ----------------------------------------------------------"
  fail "Install Python, then run this script again."
fi
echo "       Found Python $("$PY" -c 'import platform; print(platform.python_version())')"

# ---------- Step 2: virtual environment ----------
echo " [2/4] Preparing the private Python folder (.venv)..."
if [ -x ".venv/bin/python" ] && ! ".venv/bin/python" -c "import sys" >/dev/null 2>&1; then
  echo "       The old .venv folder is broken - making a new one..."
  rm -rf .venv
fi
if [ ! -x ".venv/bin/python" ]; then
  echo "       Creating .venv - this takes a few seconds the first time..."
  "$PY" -m venv .venv || fail "Could not create .venv. On Linux run: sudo apt install python3-venv"
  rm -f .venv/installed.ok
else
  echo "       .venv already exists."
fi

# ---------- Step 3: install Flask (first time only) ----------
echo " [3/4] Checking the required packages..."
if [ -f ".venv/installed.ok" ]; then
  echo "       Already installed."
else
  echo "       Installing Flask from requirements.txt - needs internet, about 1 minute..."
  .venv/bin/python -m pip install --disable-pip-version-check -r requirements.txt ||
    fail "Installing the packages FAILED. Check your internet connection and run this script again."
  echo ok > .venv/installed.ok
  echo "       Packages installed."
fi

# ---------- Step 4: start the app ----------
echo " [4/4] Starting PowerPlan - your browser will open by itself..."
POWERPLAN_LAUNCHER=1 .venv/bin/python app.py
status=$?
# 0 = normal exit, 130 = stopped with Ctrl+C: both are fine.
if [ "$status" -ne 0 ] && [ "$status" -ne 130 ]; then
  fail "PowerPlan stopped because of an error - see the messages above."
fi
echo
echo " PowerPlan has stopped."
