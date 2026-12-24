#!/usr/bin/env python3
"""Usage: phone.py <folder with the simulator builds> <output folder>

Photographs the iPhone app, then tries to send a pet from a watch simulator to its
paired iPhone simulator. Warns if nothing arrives. Needs a Mac with Xcode.
"""
import json
import os
import pathlib
import plistlib
import subprocess
import sys
import time

products, out = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
out.mkdir(parents=True, exist_ok=True)
PHONE_APP = products / "Debug-iphonesimulator/Dozy.app"
WATCH_APP = PHONE_APP / "Watch/Dozy Watch App.app"
SEEDED = 12  # nights asked for; the sample skips one of them


def simctl(*args, env=None):
    child = {f"SIMCTL_CHILD_{k}": str(v) for k, v in (env or {}).items()}
    return subprocess.run(["xcrun", "simctl", *map(str, args)], check=True, text=True,
                          stdout=subprocess.PIPE, env={**os.environ, **child}).stdout


def bundle_id(app):
    return plistlib.loads((app / "Info.plist").read_bytes())["CFBundleIdentifier"]


def find_pair():
    devices = {d["udid"]: d for group in json.loads(simctl("list", "devices", "available", "-j"))["devices"].values()
               for d in group}
    for pair in json.loads(simctl("list", "pairs", "-j"))["pairs"].values():
        if pair["phone"]["udid"] in devices and pair["watch"]["udid"] in devices:
            return pair["phone"]["udid"], pair["watch"]["udid"]
    phone = [u for u, d in devices.items() if d["name"].startswith("iPhone")][-1]
    watch = [u for u, d in devices.items() if d["name"].startswith("Apple Watch")][-1]
    simctl("pair", watch, phone)
    return phone, watch


def launch(device, app, **env):
    simctl("launch", "--terminate-running-process", device, bundle_id(app), env=env)


def photo(device, name):
    simctl("io", device, "screenshot", out / f"{name}.png")


def synced_nights(phone):
    container = pathlib.Path(simctl("get_app_container", phone, bundle_id(PHONE_APP), "data").strip())
    saved = container / f"Library/Preferences/{bundle_id(PHONE_APP)}.plist"
    if not saved.exists():
        return None
    pet = plistlib.loads(saved.read_bytes()).get("pet")
    return len(json.loads(pet)["nights"]) if pet else None


def wait_until_connected():
    state = ""
    for _ in range(40):
        pairs = json.loads(simctl("list", "pairs", "-j"))["pairs"].values()
        state = next(p["state"] for p in pairs if p["watch"]["udid"] == watch and p["phone"]["udid"] == phone)
        if "connected" in state and "disconnected" not in state:
            break
        time.sleep(3)
    print(f"Simulator pair is {state}")


phone, watch = find_pair()
pair_id = next(k for k, p in json.loads(simctl("list", "pairs", "-j"))["pairs"].items()
               if p["watch"]["udid"] == watch and p["phone"]["udid"] == phone)
print(simctl("list", "pairs"))
subprocess.run(["xcrun", "simctl", "pair_activate", pair_id])  # complains if it's already active
for device in (phone, watch):
    simctl("bootstatus", device, "-b")
wait_until_connected()

# The watch app only accepts the iPhone app named here as its companion.
companion = plistlib.loads((WATCH_APP / "Info.plist").read_bytes()).get("WKCompanionAppBundleIdentifier")
print(f"Watch app's companion: {companion}")
if companion != bundle_id(PHONE_APP):
    sys.exit("The watch app isn't linked to the iPhone app")

simctl("install", phone, PHONE_APP)

launch(phone, PHONE_APP, DOZY_SAMPLE_NIGHTS=20)
time.sleep(15)  # the first launch is slow
photo(phone, "1-week")
launch(phone, PHONE_APP, DOZY_SAMPLE_NIGHTS=20, DOZY_SAMPLE_FRIENDS=1)
time.sleep(6)
photo(phone, "1-friends")
launch(phone, PHONE_APP, DOZY_SAMPLE_NIGHTS=20, DOZY_SCROLL_TO_END=1)
time.sleep(6)
photo(phone, "1-history")

launch(phone, PHONE_APP)
time.sleep(6)
photo(phone, "2-waiting")


def try_sync():
    """Dozy sends its pet every time it opens."""
    launch(phone, PHONE_APP)
    launch(watch, WATCH_APP, DOZY_SEED_NIGHTS=SEEDED)
    for _ in range(12):
        found = synced_nights(phone)
        if found:
            return found
        time.sleep(3)
    return None


simctl("install", watch, WATCH_APP)
nights = try_sync()
time.sleep(2)
photo(phone, "3-synced")
photo(watch, "4-watch")
for name, device in (("watch", watch), ("phone", phone)):
    print(f"--- {name} sync log")
    print(simctl("spawn", device, "log", "show", "--last", "10m", "--style", "compact",
                 "--predicate", 'subsystem == "com.dozysleeppet"'))
simctl("shutdown", watch)
simctl("shutdown", phone)
if nights is None:
    # Seen on GitHub's Macs: the watch simulator insists the iPhone app isn't installed, although the
    # link checked above is right. Only a real iPhone and watch can settle it, so warn instead of failing.
    print("::warning::Sync was NOT verified: nothing reached the iPhone simulator. Test it on real devices.")
elif nights != SEEDED - 1:
    sys.exit(f"Sync failed: expected {SEEDED - 1} nights on the iPhone, found {nights}")
else:
    print(f"Sync works: {nights} nights arrived on the iPhone")
