"""Validate Stilltime's version pair and publish only verified Apple silicon builds."""
import hashlib
import json
import os
from pathlib import Path
import plistlib
import re
import subprocess
import sys

REPO = "Alec-Vitalievich/Stilltime"
ZIP = Path("Stilltime-Mac.zip")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def gh(*args):
    return subprocess.check_output(["gh", *args], text=True).strip()


def number(value):
    require(re.fullmatch(r"(0|[1-9][0-9]*)([.](0|[1-9][0-9]*)){1,2}", value), "Expected a version like 1.1 or 1.0.1")
    parts = tuple(map(int, value.split(".")))
    return parts + (0,) * (3 - len(parts))


def metadata(blob):
    pl = plistlib.loads(blob)
    version = pl["CFBundleShortVersionString"]
    number(version)
    build = pl["CFBundleVersion"]
    require(re.fullmatch("[1-9][0-9]*", build), "Expected a positive build number")
    return version, int(build)


def check():
    version, build = metadata(Path("Tools/App.plist").read_bytes())
    app = Path("Stilltime.app/Contents")
    for file in (Path("Tools/Saver.plist"), app / "Info.plist",
                 app / "PlugIns/Stilltime.saver/Contents/Info.plist"):
        require(metadata(file.read_bytes()) == (version, build), f"Version mismatch in {file}")
    previous = gh("release", "view", "--json", "tagName", "--jq", ".tagName")
    require(previous.startswith("v"), "Unexpected release tag")
    if number(version) <= number(previous[1:]):
        print(f"Verified {version} ({build}). Latest release is {previous}. Nothing to publish.")
        return None
    old = gh("api", f"repos/{REPO}/contents/Tools/App.plist?ref={previous}",
             "-H", "Accept: application/vnd.github.raw+json")
    old_version, old_build = metadata(old.encode())
    require(old_version == previous[1:] and build > old_build, "Check previous tag and increment both build numbers")
    return "v" + version


def publish(tag):
    # Re-extract the exact artifact to be uploaded and check its ticket.
    app = Path(".build/Extracted/Stilltime.app")
    saver = app / "Contents/PlugIns/Stilltime.saver"
    subprocess.run(["ditto", "-x", "-k", ZIP, app.parent], check=True)
    for bundle in (app, saver):
        require(metadata((bundle / "Contents/Info.plist").read_bytes()) ==
                metadata(Path("Tools/App.plist").read_bytes()), "Archive version mismatch")
        subprocess.run(["lipo", bundle / "Contents/MacOS/Stilltime", "-verify_arch", "arm64"], check=True)
        subprocess.run(["codesign", "--verify", "--strict", "--deep", bundle], check=True)
    subprocess.run(["xcrun", "stapler", "validate", app], check=True)
    subprocess.run(["spctl", "--assess", "--type", "execute", "--verbose=2", app], check=True)
    commit = os.environ["GITHUB_SHA"]
    require(gh("api", f"repos/{REPO}/commits/main", "--jq", ".sha") == commit, "Main advanced. Run on the latest commit.")
    checksum = hashlib.sha256(ZIP.read_bytes()).hexdigest()
    site = "https://alec-vitalievich.github.io/Stilltime/"
    notes = (subprocess.check_output(["git", "log", "-1", "--format=%s"], text=True).strip()
             + f"\n\n[Preview and install]({site}#install) · Apple silicon · macOS 14+"
             + "\n\nDeveloper ID signed and notarized by Apple. The ticket is stapled to Stilltime.app."
             + f"\n\nSHA-256 `{checksum}`")
    drafts = json.loads(gh("api", f"repos/{REPO}/releases?per_page=100"))
    existing = next((item for item in drafts if item["tag_name"] == tag), None)
    if existing:
        require(existing["draft"] and existing["target_commitish"] == commit and
                existing["body"].endswith(f"`{checksum}`"), "Review existing release before retrying")
        if not existing["assets"]:
            gh("release", "upload", tag, ZIP.name)
    else:
        gh("release", "create", tag, ZIP.name, "--draft", "--target", commit,
           "--title", "Stilltime " + tag[1:], "--notes", notes)
    out = Path(".build/Downloaded")
    out.mkdir(exist_ok=True)
    gh("release", "download", tag, "-p", ZIP.name, "-D", str(out))
    require((out / ZIP.name).read_bytes() == ZIP.read_bytes(), "Uploaded ZIP mismatch")
    gh("release", "edit", tag, "--draft=false", "--latest")
    print("Published", tag, checksum)


if __name__ == "__main__":
    require(os.environ["GITHUB_REPOSITORY"] == REPO, "Unexpected repository")
    tag = check()
    if tag and sys.argv[1:] == ["publish"]:
        require(os.environ["NEW_TAG"] == tag, "Unexpected release version")
        publish(tag)
    elif tag:
        with open(os.environ["GITHUB_ENV"], "a") as env:
            print("NEW_TAG=" + tag, file=env)
