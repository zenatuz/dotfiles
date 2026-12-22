#!/usr/bin/python3
"""Open a docker-minipc Rex directory in VS Code through an SSH forward."""

import os
import subprocess
import sys
import time


REX = "/opt/homebrew/bin/rex"
CODE = "/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
FORWARD = "127.0.0.1:49189:127.0.0.1:22"


def fail(message):
    print(message, file=sys.stderr)
    sys.exit(1)


def listener_pids():
    result = subprocess.run(
        ["/usr/sbin/lsof", "-nP", "-t", "-iTCP:49189", "-sTCP:LISTEN"],
        capture_output=True, text=True, timeout=5,
    )
    if result.returncode not in (0, 1):
        fail("Could not check the Rex tunnel port")
    return result.stdout.split()


def is_our_forward(pid):
    result = subprocess.run(
        ["/bin/ps", "-p", pid, "-o", "command="],
        capture_output=True, text=True, timeout=5,
    )
    command = result.stdout
    return result.returncode == 0 and "rex" in command and "docker-minipc" in command and FORWARD in command


def main():
    if len(sys.argv) != 3 or not sys.argv[1].startswith("session:") or not sys.argv[2].startswith("/"):
        fail("Invalid Rex session or directory")

    pids = listener_pids()
    if pids and not all(is_our_forward(pid) for pid in pids):
        fail("Port 49189 is already in use by another process")

    tunnel = None
    if not pids:
        tunnel = subprocess.Popen(
            [REX, "-S", "docker-minipc", "forward", "new", "-s", sys.argv[1], "-L", FORWARD],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            start_new_session=True,
        )
        for _ in range(40):
            pids = listener_pids()
            if pids:
                break
            if tunnel.poll() is not None:
                fail("Could not start the Rex SSH tunnel")
            time.sleep(0.1)
        if not pids or not all(is_our_forward(pid) for pid in pids):
            tunnel.terminate()
            fail("The Rex SSH tunnel did not start or its port was taken")

    try:
        check = subprocess.run(
            ["/usr/bin/ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=5", "rex-docker-minipc", "true"],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE,
            text=True, timeout=8,
        )
        if check.returncode:
            if tunnel is not None:
                tunnel.terminate()
            fail("SSH verification failed: " + check.stderr.strip())
        env = os.environ.copy()
        env.pop("ELECTRON_RUN_AS_NODE", None)
        subprocess.Popen(
            [CODE, "--new-window", "--remote", "ssh-remote+rex-docker-minipc", sys.argv[2].rstrip("/") + "/"],
            stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
            env=env, start_new_session=True,
        )
    except (OSError, subprocess.TimeoutExpired) as exc:
        if tunnel is not None:
            tunnel.terminate()
        fail("Could not open VS Code: " + str(exc))


if __name__ == "__main__":
    main()
