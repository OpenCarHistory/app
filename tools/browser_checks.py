"""Run every tools/check_*.py on the /app/ build. Report categories, never raw output."""
from concurrent.futures import ThreadPoolExecutor
from importlib.metadata import version
import os
from pathlib import Path
import runpy
import signal
import subprocess
import sys
import time
import traceback

TOOLS = Path(__file__).resolve().parent
INDEX = TOOLS.parent / "build/web/index.html"
LIMIT = 300
# Each check drives its own browser and server. Leave one processor to the system.
PARALLEL = min(3, max(1, (os.cpu_count() or 1) - 1))


def scripts():
    # Longest first, so that no long check is left to run alone at the end.
    first = ("check_visit.py", "check_dossier.py", "check_offline.py")
    return sorted(TOOLS.glob("check_*.py"), key=lambda path: (
        first.index(path.name) if path.name in first else len(first), path.name))


def reason(exc):
    """Fixed category and position in the scripts. Other messages may quote a field."""
    message = str(exc) if type(exc) in (RuntimeError, SystemExit) else type(exc).__name__
    # verify() in check_dossier.py replaces the original error with a category.
    source = exc.__context__ if isinstance(exc, SystemExit) and exc.__context__ else exc
    places = [f"{Path(frame.filename).name}:{frame.lineno}"
              for frame in traceback.extract_tb(source.__traceback__)
              if Path(frame.filename).parent == TOOLS and frame.filename != __file__]
    return " · ".join([message, " > ".join(places)] if places else [message])


def child(path):
    sys.argv = [path]
    sys.path.insert(0, str(TOOLS))
    try:
        runpy.run_path(path, run_name="__main__")
    except BaseException as exc:
        if isinstance(exc, SystemExit) and not exc.code:
            return
        print(reason(exc), flush=True)
        raise SystemExit(1) from None


def launch(path):
    start = time.monotonic()
    # The error output may hold a raw trace, so it is dropped.
    process = subprocess.Popen([sys.executable, "-B", __file__, str(path)], cwd=TOOLS.parent,
                               stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                               text=True, start_new_session=True)
    try:
        report = process.communicate(timeout=LIMIT)[0]
    except subprocess.TimeoutExpired:
        os.killpg(process.pid, signal.SIGKILL)
        process.communicate()
        report = f"no result after {LIMIT} s"
    state = "failed" if process.returncode else "passed"
    print(f"{path.name} {state} in {time.monotonic() - start:.0f} s", flush=True)
    for line in report.splitlines():
        print("  " + line, flush=True)
    return not process.returncode


def main():
    if not INDEX.is_file() or '<base href="/app/">' not in INDEX.read_text(encoding="utf-8"):
        raise SystemExit("The browser checks need a build for /app/. Run "
                         "CI=true GITHUB_REPOSITORY=OpenCarHistory/app bash tools/check.sh first.")
    browser = subprocess.run([os.environ["CHROMIUM"], "--version"], check=True,
                             capture_output=True, text=True).stdout.strip()
    print(browser, "· Playwright", version("playwright"), "· pypdf", version("pypdf"), flush=True)
    with ThreadPoolExecutor(PARALLEL) as pool:
        results = list(pool.map(launch, scripts()))
    if not all(results):
        raise SystemExit(f"{results.count(False)} of {len(results)} browser checks failed")
    print(f"{len(results)} browser checks passed")


if __name__ == "__main__":
    child(sys.argv[1]) if len(sys.argv) > 1 else main()
