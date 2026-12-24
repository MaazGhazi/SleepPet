#!/usr/bin/env python3
"""Registers Dozy with Apple through the App Store Connect API. Safe to run again: it only adds what's missing.

Needs ASC_KEY_ID, ASC_ISSUER_ID and ASC_KEY_P8 in the environment, plus `pip install pyjwt cryptography`.
"""
import datetime
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

PHONE = "com.dozysleeppet.k7q2x"
TEAM = "2D46D3MG2X"
IDS = [(PHONE, "Dozy", "GAME_CENTER"), (f"{PHONE}.watchkitapp", "Dozy Watch", "HEALTHKIT")]
LEADERBOARD = "weekly_growth"


def token():
    import jwt
    now = int(time.time())
    return jwt.encode({"iss": os.environ["ASC_ISSUER_ID"].strip(), "iat": now, "exp": now + 900,
                       "aud": "appstoreconnect-v1"},
                      os.environ["ASC_KEY_P8"].strip() + "\n", algorithm="ES256",
                      headers={"kid": os.environ["ASC_KEY_ID"].strip()})


def call(method, path, body=None, missing_ok=False):
    request = urllib.request.Request(f"https://api.appstoreconnect.apple.com/{path}", method=method,
                                     data=json.dumps(body).encode() if body else None,
                                     headers={"Authorization": f"Bearer {AUTH}", "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.loads(response.read() or b"{}")
    except urllib.error.HTTPError as error:
        if missing_ok and error.code == 404:
            return {"data": None}
        problems = json.loads(error.read() or b"{}").get("errors", [])
        reasons = "; ".join(p.get("detail") or p.get("title", "") for p in problems)
        sys.exit(f"::error::Apple refused {method} {path.split('?')[0]} ({error.code}): {reasons}")


def create(kind, attributes=None, **related):
    data = {"type": kind, "relationships": {name: {"data": {"type": t, "id": i}} for name, (t, i) in related.items()}}
    if attributes:
        data["attributes"] = attributes
    if not related:
        del data["relationships"]
    return call("POST", f"v1/{kind}", {"data": data})["data"]


def find(path, attribute, value):
    """Filters match loosely, so compare exactly."""
    return next((d for d in call("GET", path)["data"] if d["attributes"][attribute] == value), None)


def next_monday(now):
    """Midnight on the US East Coast in winter."""
    monday = (now + datetime.timedelta(days=(7 - now.weekday()) % 7)).replace(hour=5, minute=0, second=0, microsecond=0)
    return monday if monday > now + datetime.timedelta(hours=1) else monday + datetime.timedelta(days=7)


def main():
    for identifier, name, capability in IDS:
        query = urllib.parse.urlencode({"filter[identifier]": identifier, "limit": 200})
        app_id = find(f"v1/bundleIds?{query}", "identifier", identifier)
        if not app_id:
            app_id = create("bundleIds", {"identifier": identifier, "name": name, "platform": "IOS"})
            print(f"Registered {identifier}")
        team = app_id["attributes"].get("seedId")
        if team and team != TEAM:
            sys.exit(f"::error::This key belongs to team {team}, but the project uses {TEAM}")
        enabled = call("GET", f"v1/bundleIds/{app_id['id']}/bundleIdCapabilities")["data"]
        if capability not in [c["attributes"]["capabilityType"] for c in enabled]:
            create("bundleIdCapabilities", {"capabilityType": capability}, bundleId=("bundleIds", app_id["id"]))
            print(f"Turned on {capability} for {identifier}")
        print(f"{identifier} is ready")

    app = find(f"v1/apps?{urllib.parse.urlencode({'filter[bundleId]': PHONE})}", "bundleId", PHONE)
    if not app:
        print(f"::warning::Next, create the app in App Store Connect with bundle ID {PHONE}, then run this again")
        return
    detail = call("GET", f"v1/apps/{app['id']}/gameCenterDetail", missing_ok=True)["data"] \
        or create("gameCenterDetails", app=("apps", app["id"]))
    board = find(f"v1/gameCenterDetails/{detail['id']}/gameCenterLeaderboards?limit=200", "vendorIdentifier", LEADERBOARD)
    if not board:
        start = next_monday(datetime.datetime.now(datetime.timezone.utc))
        board = create("gameCenterLeaderboards", {
            "referenceName": "Weekly growth", "vendorIdentifier": LEADERBOARD, "defaultFormatter": "INTEGER",
            "submissionType": "BEST_SCORE", "scoreSortType": "DESC",
            "recurrenceStartDate": start.strftime("%Y-%m-%dT%H:%M:%SZ"), "recurrenceDuration": "P7D",
            "recurrenceRule": "FREQ=WEEKLY;INTERVAL=1",
        }, gameCenterDetail=("gameCenterDetails", detail["id"]))
        print(f"Created the weekly leaderboard, starting {start:%A %d %B %H:%M} UTC")
    if not call("GET", f"v1/gameCenterLeaderboards/{board['id']}/localizations")["data"]:
        create("gameCenterLeaderboardLocalizations", {"locale": "en-US", "name": "Weekly growth"},
               gameCenterLeaderboard=("gameCenterLeaderboards", board["id"]))
    print("The app and leaderboard are ready")


if __name__ == "__main__":
    AUTH = token()
    main()
