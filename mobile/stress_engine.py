# SPDX-License-Identifier: GPL-3.0-only
import random
import re
from engine_bootstrap import validate

def run():
    rng = random.Random(20261215)
    accepted = rejected = 0
    alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-_"
    for i in range(1_000_000):
        port = rng.randrange(-1000, 70000)
        token = alphabet[:32] + str(i)
        mode = i % 8
        if mode == 1: token = token[:31]
        elif mode == 2: token += "\\n"
        elif mode == 3: token = "a" * 129
        elif mode == 4: port = str(port)
        elif mode == 5: token = None
        elif mode == 6: token = "a" * 128
        elif mode == 7: port = rng.choice([1023, 1024, 65535, 65536])
        expected = type(port) is int and 1024 <= port <= 65535 and isinstance(token, str) and re.fullmatch(r"[A-Za-z0-9_-]{32,128}", token) is not None
        try:
            validate(port, token)
            actual = True
        except ValueError:
            actual = False
        if actual != expected:
            raise AssertionError(f"Validation mismatch at case {i}")
        accepted += actual
        rejected += not actual
    print(f"1,000,000 cases: {accepted} accepted, {rejected} rejected, zero mismatches")

if __name__ == "__main__":
    run()
