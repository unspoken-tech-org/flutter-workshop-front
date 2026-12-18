#!/usr/bin/env python3
"""Runs Patrol groups in parallel on Linux. Called by `run.sh linux --jobs N`.

    run_jobs.py <jobs> <group>=<file> [<file>...] ...

Each worker takes the next group of one shared queue and runs the serial run.sh
on it, inside its own copy of this checkout, with its own KWin and its own stack
(workshop-e2e-stack/scripts/worker.sh). Env, logs and exit status: see run.sh.

Nothing is stopped by name or by PID file: every process a worker starts inherits
PATROL_WORKER_TMP, which is unique to the run, and that is what the cleanup looks
for. The lock file keeps what the next run needs to clean up after a `kill -9`.
"""

import fcntl
import glob
import json
import os
import re
import secrets
import shutil
import signal
import socket
import subprocess
import sys
import tempfile
import threading
import time
import traceback
import urllib.request
from pathlib import Path

# Slowest first, so that no long group is left alone at the end. A group that is
# not here runs before these.
SLOWEST_FIRST = """
    new_order_core new_order_search orders_dashboard catalog commercial_whatsapp
    duplicates_merge closed_orders_actions customers_base closed_orders_readonly
    warranty_delivery customers_cnpj faults photos commercial_offline revisions auth
    label_scan label_scan_new label_scan_blurry label_scan_empty label_scan_partial
""".split()

GB_PER_WORKER = 3
# Below the ephemeral range of the kernel and away from the stack (18100-18399).
# With a shared port, a worker would talk to the app of another one.
APP_PORT_BASE = 28100
# worker.sh needs up to 6 s to roll back, plus the API that is shutting down.
TERM_GRACE = 20

ROOT = Path.cwd()
OUT = ROOT / "build/patrol"
COPIES = (
    Path(os.environ.get("XDG_CACHE_HOME") or Path.home() / ".cache")
    / "workshop-patrol/workers"
)
RUNTIME = Path(os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}")
KWIN_SCRIPT = "scripts/patrol/headless_kwin.sh"

stop = threading.Event()  # interrupted: start nothing else and clean up
stop_codes = []  # exit status of each interruption, in order
print_lock = threading.Lock()


def say(text):
    with print_lock:
        try:
            print(text, flush=True)
        except OSError:
            # The reader (`| tee`, the terminal) is gone. Clean up in silence.
            stop_codes.append(128 + signal.SIGPIPE)
            stop.set()
            os.dup2(os.open(os.devnull, os.O_WRONLY), 1)


def die(message):
    say_error(message)
    sys.exit(2)


def say_error(message):
    with print_lock:
        try:
            print(f"patrol: {message}", file=sys.stderr, flush=True)
        except OSError:
            os.dup2(os.open(os.devnull, os.O_WRONLY), 2)


def on_signal(number, _frame):
    # A signal says more about the interruption than the pipe it may also break.
    if 128 + signal.SIGPIPE in stop_codes:
        stop_codes.clear()
    stop_codes.append(128 + number)
    stop.set()


def run(command, log, env, cwd=None, interruptible=True):
    """Exit status of [command], or None if the run was interrupted meanwhile.

    The command gets its own session: Ctrl+C reaches only this process, which
    then stops things in order. Its output goes to a file because the adb daemon
    that Patrol starts outlives it and would hold a pipe open.
    """
    with open(log, "ab") as output:
        process = subprocess.Popen(
            command,
            env=env,
            cwd=cwd,
            stdin=subprocess.DEVNULL,
            stdout=output,
            stderr=subprocess.STDOUT,
            start_new_session=True,
        )
    while True:
        try:
            return process.wait(timeout=0.1)
        except subprocess.TimeoutExpired:
            if interruptible and stop.is_set():
                return None


# --- What a run leaves behind -------------------------------------------------


def kwin_suffix(k, tmp):
    return f"-{os.path.basename(tmp)}-w{k}"


def argv_of(pid):
    try:
        line = Path(f"/proc/{pid}/cmdline").read_bytes().decode(errors="replace")
    except OSError:
        line = ""
    return line.split("\0") if line else []


def is_worker_kwin(pid, k, tmp):
    # kwin_wayland has file capabilities, so its environment is not readable: the
    # name of the socket has what makes the run unique.
    argv = argv_of(pid)
    names = [os.path.basename(arg) for arg in argv[:2]]
    return "kwin_wayland" in names and any(
        arg.startswith("wayland-agent-") and arg.endswith(kwin_suffix(k, tmp)) for arg in argv
    )


def worker_pids(k, tmp):
    """Live processes that worker [k] of the run that used [tmp] started."""
    marker = f"PATROL_WORKER_TMP={tmp}/w{k}".encode()
    pids = []
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            environ = Path(f"/proc/{entry}/environ").read_bytes()
        except OSError:
            environ = b""
        if marker in environ.split(b"\0"):
            # The adb daemon is shared by the whole session: not ours to stop.
            ours = os.path.basename((argv_of(entry) or [""])[0]) != "adb"
        else:
            ours = is_worker_kwin(entry, k, tmp)
        if ours:
            pids.append(int(entry))
    return pids


def stop_processes(k, tmp):
    """Stops all of worker [k] and waits for it. False if something survives.

    Scans again until nothing is left: worker.sh and waha-group.sh may still be
    starting the API when they get the signal, and `worker.sh down` must only run
    after they are gone.
    """
    signalled = set()
    deadline = time.monotonic() + TERM_GRACE
    empty_scans = 0
    # Twice: in the middle of an exec, a process has no environment to read.
    while empty_scans < 2:
        pids = worker_pids(k, tmp)
        empty_scans = 0 if pids else empty_scans + 1
        late = time.monotonic() - deadline
        if pids and late > 5:
            return False
        for pid in pids:
            # No command line: also an exec, maybe of adb. The next scan tells.
            if not argv_of(pid) or (pid in signalled and late < 0):
                continue
            signalled.add(pid)
            try:
                os.kill(pid, signal.SIGTERM if late < 0 else signal.SIGKILL)
            except OSError:
                pass
        time.sleep(0.1)
    return True


def tear_down(k, stack, tmp, log):
    """Removes all that worker [k] created. Never interrupted."""
    clean = stop_processes(k, tmp)
    for path in glob.glob(f"{RUNTIME}/wayland-agent-*{kwin_suffix(k, tmp)}*"):
        Path(path).unlink(missing_ok=True)
    env = {**os.environ, "PATROL_WORKER_TMP": f"{tmp}/w{k}"}
    command = ["bash", f"{stack}/scripts/worker.sh", "down", str(k)]
    if not os.path.isfile(command[1]):
        # The stack of a killed run was deleted: `up` says how to drop its database.
        return clean
    if run(command, log, env, interruptible=False) and run(
        command, log, env, interruptible=False
    ):
        clean = False
    if not clean:
        say_error(f"could not clean up worker {k}; see {log} and run: {' '.join(command)}")
    return clean


def new_tmp():
    return os.path.join(tempfile.gettempdir(), f"patrol-jobs.{secrets.token_hex(4)}")


def valid_state(text):
    """The state that [text] holds, or None if it is not what a run writes.

    The cleanup deletes the folder it names. It may be outside the current TMPDIR,
    which can change between runs: the name is what tells a folder of ours.
    """
    try:
        state = json.loads(text)
        stack, tmp, workers = state["stack"], state["tmp"], state["workers"]
        folder, name = os.path.split(tmp)
        valid = (
            os.path.isabs(stack)
            and os.path.isabs(folder)
            and os.path.normpath(tmp) == tmp
            and re.fullmatch(r"patrol-jobs\.[0-9a-f]{8}", name)
            and workers
            and all(type(k) is int and 1 <= k <= 3 for k in workers)
        )
    except (ValueError, TypeError, KeyError, RecursionError):
        return None
    return state if valid else None


class Session:
    """The lock of the only parallel run of this user, and what the run created.

    The copies and the databases have fixed names.
    """

    def __init__(self):
        self.path = path = RUNTIME / "workshop-patrol-jobs.lock"
        try:
            self.file = open(path, "a+", encoding="utf-8", errors="replace")
            fcntl.flock(self.file, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except BlockingIOError:
            die("another --jobs run is in progress; wait for it or stop it")
        except OSError as error:
            die(f"could not lock {path}: {error}")

    def save(self, state):
        self.file.seek(0)
        self.file.truncate()
        self.file.write(json.dumps(state) if state else "")
        self.file.flush()

    def recover(self):
        """Cleans up after a run that was killed."""
        self.file.seek(0)
        saved = self.file.read()
        if not saved:
            return
        state = valid_state(saved)
        if not state:
            say_error(
                f"{self.path} does not describe a run, so nothing was cleaned up. If a run was "
                "killed, stop what is left of it and run `worker.sh down <k>` of its "
                f"workshop-e2e-stack. The file had: {saved[:500]!r}"
            )
            self.save(None)
            return
        say("patrol: cleaning up after a run that did not finish")
        OUT.mkdir(parents=True, exist_ok=True)
        log = OUT / "cleanup.log"
        stack, tmp = state["stack"], state["tmp"]
        if not all([tear_down(k, stack, tmp, log) for k in state["workers"]]):
            sys.exit(2)
        self.finish(tmp)

    def finish(self, tmp):
        """Nothing is left. Until here, the next run would clean up [tmp]."""
        shutil.rmtree(tmp, ignore_errors=True)
        self.save(None)


# --- Checks before the run ------------------------------------------------------


def capture(command, env=None):
    """(exit status, output) of a short command that Ctrl+C does not reach."""
    result = subprocess.run(
        command,
        env=env,
        stdin=subprocess.DEVNULL,
        stdout=subprocess.PIPE,
        stderr=subprocess.DEVNULL,
        text=True,
        start_new_session=True,
    )
    return result.returncode, result.stdout


def stack_defaults(stack):
    """API_DIR of the stack. Exits if Postgres or the S3 gateway is down."""
    script = """
        source "$1/scripts/lib.sh"
        PGCONNECT_TIMEOUT=5 e2e_psql -tAc 'SELECT 1' > /dev/null &&
          e2e_s3_healthy || exit 9
        printf '%s' "${API_DIR:-}"
    """
    env = {
        **os.environ,
        "E2E_LIB_READONLY": "1",
        "E2E_USE_PORTLESS": "0",
        "E2E_DB_NAME": "postgres",
    }
    status, api = capture(["bash", "-c", script, "_", stack], env)
    if status:
        die(f"Postgres or the S3 gateway is down; run: bash {stack}/scripts/db-up.sh")
    return api


def open_stack_api(stack):
    """Checkout that the API of the normal stack runs, if it is up."""
    try:
        os.kill(int(Path(stack, ".runs/api.pid").read_text()), 0)
        directory = Path(stack, ".runs/api.source").read_text().splitlines()[2]
    except (OSError, ValueError, IndexError):
        return ""
    return directory if os.path.isdir(directory) else ""


def git(directory, *args):
    return capture(["git", "-C", directory, *args])[1].strip()


def choose_api(stack):
    default = stack_defaults(stack)
    api = os.environ.get("API_DIR") or open_stack_api(stack) or default
    if not os.access(Path(api, "gradlew"), os.X_OK):
        die(f"no API checkout at '{api}'; set API_DIR")
    api = os.path.realpath(api)
    changed = " + local changes" if git(api, "status", "--porcelain") else ""
    say(f"patrol: API {api} @ {git(api, 'rev-parse', 'HEAD') or 'no commit'}{changed}")
    return api


def check_memory(workers):
    if os.environ.get("PATROL_SKIP_MEMORY_CHECK") == "1":
        return
    # PATROL_MEMINFO is for test-jobs.sh.
    meminfo = Path(os.environ.get("PATROL_MEMINFO", "/proc/meminfo")).read_text()
    available = int(meminfo.split("MemAvailable:")[1].split()[0]) / 1024**2
    if available < workers * GB_PER_WORKER:
        die(
            f"{workers} workers need {workers * GB_PER_WORKER} GB of free memory and there are "
            f"{available:.1f} GB: {int(available // GB_PER_WORKER)} would fit "
            "(PATROL_SKIP_MEMORY_CHECK=1 skips this check)"
        )


# --- The run ----------------------------------------------------------------------


class Queue:
    def __init__(self, groups):
        self.lock = threading.Lock()
        self.pending = sorted(
            groups, key=lambda g: SLOWEST_FIRST.index(g) if g in SLOWEST_FIRST else -1
        )
        self.results = []  # (group, worker, result, seconds)

    def take(self):
        with self.lock:
            return self.pending.pop(0) if self.pending else None

    def record(self, *result):
        with self.lock:
            self.results.append(result)


class Worker(threading.Thread):
    def __init__(self, k, stack, api, tmp, groups, queue):
        super().__init__()
        self.k, self.stack, self.groups, self.queue = k, stack, groups, queue
        self.run_tmp = tmp
        self.tmp = Path(tmp, f"w{k}")
        self.copy = COPIES / f"w{k}"
        self.out = OUT / f"w{k}"
        self.log = self.out / "worker.log"
        self.clean = False
        self.env = {
            **os.environ,
            "PATROL_WORKER_TMP": str(self.tmp),
            "TMPDIR": str(self.tmp),
            # Tomcat leaves its folders behind, and Java ignores TMPDIR.
            "JAVA_TOOL_OPTIONS": f"{os.environ.get('JAVA_TOOL_OPTIONS', '')} "
            f"-Djava.io.tmpdir={self.tmp}",
            "API_DIR": api,
        }

    def run(self):
        try:
            self.work()
        except Exception as error:  # the other workers go on
            say_error(f"worker {self.k} stopped: {error!r}")
        finally:
            self.clean = tear_down(self.k, self.stack, self.run_tmp, self.log)

    def work(self):
        for directory in (self.tmp / "data", self.tmp / "config", self.out):
            directory.mkdir(parents=True, exist_ok=True)
        problem = self.start_up()
        if problem:
            if not stop.is_set():
                say_error(f"worker {self.k} did not start: {problem}; see {self.log}")
            return
        while not stop.is_set() and self.queue.pending:
            problem = self.problem()
            if problem:
                say_error(f"worker {self.k} is down: {problem}; see {self.out}")
                return
            group = self.queue.take()
            if group is None or not self.run_group(group):
                return

    def sync(self):
        """Makes the copy equal to the checkout. Returns what went wrong.

        Keeps build/ and .dart_tool/ of the copy, which git ignores, for the
        incremental build. Ninja builds what is newer than its last build, so a
        file that changes must get the current time, whatever its time in the
        checkout, and a file that does not change must keep its own.
        """
        # The native plugins that build/linux has. A copy without it is not ours or
        # is from before the times were right.
        built_plugins = self.copy / "build/patrol-native-plugins.json"
        if not built_plugins.exists():
            shutil.rmtree(self.copy, ignore_errors=True)
            built_plugins.parent.mkdir(parents=True)
            built_plugins.write_text("[]")
        # --delete-after: by then the copy has the new .gitignore.
        rsync = ["rsync", "-a", "--no-times", "--checksum", "--delete-after"]
        rsync += ["--filter=:- .gitignore", "--exclude=/.git", f"{ROOT}/", f"{self.copy}/"]
        if run(rsync, self.log, self.env) != 0:
            return "could not copy the checkout"
        # `flutter build` skips it when the files are older than the last one.
        # Offline first: otherwise it fails without network even with all in the cache.
        pub_get = [os.environ["FLUTTER"], "pub", "get", "--enforce-lockfile"]
        if (
            run([*pub_get, "--offline"], self.log, self.env, self.copy) != 0
            and run(pub_get, self.log, self.env, self.copy) != 0
        ):
            return "flutter pub get failed (is pubspec.lock up to date?)"
        # The files of a plugin in the pub cache are as old as their download, so
        # ninja would not notice another version either.
        resolved = json.loads((self.copy / ".flutter-plugins-dependencies").read_text())
        plugins = json.dumps([[p["name"], p["path"]] for p in resolved["plugins"]["linux"]])
        if plugins != built_plugins.read_text():
            shutil.rmtree(self.copy / "build/linux", ignore_errors=True)
            built_plugins.write_text(plugins)
        return None

    def start_up(self):
        """Creates the copy, the stack and the KWin. Returns what went wrong."""
        problem = self.sync()
        if problem:
            return problem
        worker_sh = ["bash", f"{self.stack}/scripts/worker.sh", "up", str(self.k)]
        if run(worker_sh, self.log, self.env) != 0:
            return "its stack did not start"
        worker_env = self.runs_dir / "worker.env"
        source = ["bash", "-c", 'source "$1" && env -0', "_", worker_env]
        variables = capture(source, self.env)[1].split("\0")
        self.env = dict(item.split("=", 1) for item in variables if item)
        self.env |= {
            "E2E_DIR": self.stack,
            "PATROL_OUT_DIR": str(self.out),
            "PATROL_APP_SERVER_PORT": str(APP_PORT_BASE + self.k),
            "KWIN_SOCKET_SUFFIX": kwin_suffix(self.k, self.run_tmp),
            "XDG_DATA_HOME": str(self.tmp / "data"),
            "XDG_CONFIG_HOME": str(self.tmp / "config"),
        }
        # One KWin for all the groups: run.sh uses the socket it finds.
        start = f'source {KWIN_SCRIPT} && start_headless_kwin "$WINDOW" "$1"'
        if run(["bash", "-c", start, "_", self.out], self.log, self.env, self.copy) != 0:
            return "its KWin did not start"
        return None

    @property
    def runs_dir(self):
        return Path(self.stack, f".runs/workers/w{self.k}")

    def problem(self):
        """Why the worker can not run another group, or None if it can."""
        kwin_pid = (self.out / "kwin.pid").read_text().strip()
        if not is_worker_kwin(kwin_pid, self.k, self.run_tmp):
            return "its KWin stopped"
        if (self.runs_dir / "waha-group.state").exists():
            return "waha-group.sh down did not finish"
        for attempt in range(3):
            if attempt:
                time.sleep(1)
            try:
                port = int(self.env["E2E_PROXY_PORT"])
                socket.create_connection(("127.0.0.1", port), timeout=5).close()
                url = f"http://127.0.0.1:{self.env['E2E_API_PORT']}/actuator/health"
                opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
                opener.open(url, timeout=5).close()
                return None
            except OSError as error:
                reason = error
        return f"its API or proxy does not answer ({reason})"

    def run_group(self, group):
        """Returns whether the worker can go on."""
        log = self.out / f"run-{group}.log"
        command = ["bash", "scripts/patrol/run.sh", "linux", *self.groups[group]]
        result = "not run"
        start = time.monotonic()
        try:
            status = run(command, log, self.env, self.copy)
            if status is None:
                result = "interrupted"
                return False
            problem = None
            if status < 0:
                problem = f"run.sh was killed by signal {-status}"
            elif status:
                problem = self.problem()
            if not problem:
                result = {0: "passed", 1: "FAILED"}.get(status, result)
            text = log.read_text(errors="replace").rstrip()
            if result == "not run":
                text += f"\nlinux {group}: could not run on worker {self.k}"
                text += f", which is down: {problem}" if problem else f" (exit {status})"
            say(text.lstrip("\n"))
            return not problem
        finally:
            self.queue.record(group, self.k, result, time.monotonic() - start)


def execute():
    """Runs the groups. Returns the exit status."""
    for number in (signal.SIGINT, signal.SIGTERM, signal.SIGHUP):
        # Under nohup, HUP is ignored and stays so. INT is also ignored in any
        # `command &` of a script, but there Ctrl+C must work.
        if number != signal.SIGHUP or signal.getsignal(number) != signal.SIG_IGN:
            signal.signal(number, on_signal)
    start = time.monotonic()
    groups = {}
    for unit in sys.argv[2:]:
        group, files = unit.split("=", 1)
        groups[group] = files.split()
    workers = range(1, min(int(sys.argv[1]), len(groups)) + 1)
    # worker.sh records its real path as the owner of the database.
    stack = os.path.realpath(os.environ["E2E_DIR"])
    if not os.path.isfile(f"{stack}/scripts/worker.sh"):
        die(f"{stack} has no scripts/worker.sh; update workshop-e2e-stack")
    if not shutil.which("rsync"):
        die("rsync not found")

    session = Session()
    session.recover()
    api = choose_api(stack)
    check_memory(len(workers))
    if stop.is_set():
        return stop_codes[0]

    # Only what a parallel run writes: a serial one may be using the rest.
    for k in (1, 2, 3):
        shutil.rmtree(OUT / f"w{k}", ignore_errors=True)
    (OUT / "cleanup.log").unlink(missing_ok=True)
    tmp = new_tmp()
    session.save({"stack": stack, "tmp": tmp, "workers": list(workers)})
    queue = Queue(groups)
    threads = []
    try:
        os.mkdir(tmp, 0o700)
        say(f"patrol: {len(groups)} groups on {len(workers)} workers (logs: {OUT}/w<k>/)")
        for k in workers:
            worker = Worker(k, stack, api, tmp, groups, queue)
            worker.start()
            threads.append(worker)
        while any(thread.is_alive() for thread in threads) and not stop.is_set():
            time.sleep(0.1)
        if stop.is_set():
            say("patrol: interrupted; cleaning up")
    except Exception:
        stop.set()
        raise
    finally:
        for thread in threads:
            thread.join()
        clean = all(thread.clean for thread in threads)
        if clean:
            session.finish(tmp)

    rows = queue.results + [(group, "-", "not run", 0) for group in queue.pending]
    width = max(len(group) for group in groups)
    lines = [f"  {'group':{width}}  worker  {'result':11}  time"]
    for group, k, result, seconds in rows:
        worker = f"w{k}" if k != "-" else k
        lines.append(f"  {group:{width}}  {worker:6}  {result:11}  {seconds:.0f}s")
    results = [row[2] for row in rows]
    total = f"{results.count('passed')} of {len(groups)} groups passed"
    say("\n".join(["", *lines, f"patrol: {total} in {time.monotonic() - start:.0f}s"]))

    if stop_codes:
        return stop_codes[0]
    if not clean or "not run" in results:
        return 2
    return 1 if "FAILED" in results else 0


def main():
    try:
        sys.exit(execute())
    except Exception:
        # 1 would mean that a test failed.
        die(f"internal error\n{traceback.format_exc()}")


if __name__ == "__main__":
    main()
