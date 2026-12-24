#!/usr/bin/env python3
"""Usage: phone.py <folder with the simulator builds> <output folder>

Photographs the iPhone app, then checks that a pet travels from a watch simulator
to its paired iPhone simulator. Needs a Mac with Xcode.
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



def watch_app_installed():
    return subprocess.run(["xcrun", "simctl", "get_app_container", watch, bundle_id(WATCH_APP)],
                          capture_output=True).returncode == 0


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


# Simulators don't always tell the watch about an iPhone app installed this way, so try a few routes.
def from_phone():
    for _ in range(20):  # on real devices the iPhone installs the watch app by itself
        if watch_app_installed():
            return
        time.sleep(3)
    print("The iPhone didn't install the watch app by itself")
    simctl("install", watch, WATCH_APP)


def phone_again():
    simctl("install", phone, PHONE_APP)


def restart():
    for device in (watch, phone):
        simctl("shutdown", device)
    for device in (phone, watch):
        simctl("bootstatus", device, "-b")
    wait_until_connected()


nights = None
for route in (from_phone, phone_again, restart):
    route()
    nights = try_sync()
    print(f"Route {route.__name__}: {nights} nights")
    if nights:
        break
time.sleep(2)
photo(phone, "3-synced")
photo(watch, "4-watch")
for name, device in (("watch", watch), ("phone", phone)):
    print(f"--- {name} sync log")
    print(simctl("spawn", device, "log", "show", "--last", "10m", "--style", "compact",
                 "--predicate", 'subsystem == "com.dozysleeppet"'))
    if not nights:
        installs = simctl("spawn", device, "log", "show", "--last", "10m", "--style", "compact", "--predicate",
                          'process == "appconduitd" AND eventMessage CONTAINS[c] "dozy"')
        print(f"--- {name} companion install log", *installs.splitlines()[-25:], sep="\n")
simctl("shutdown", watch)
simctl("shutdown", phone)
if nights != SEEDED - 1:
    sys.exit(f"Sync failed: expected {SEEDED - 1} nights on the iPhone, found {nights}")
print(f"Sync works: {nights} nights arrived on the iPhone")
