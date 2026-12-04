#!/usr/bin/env python3
"""Adds one release to a Sparkle appcast.

Reads the live appcast from --feed-url (a 404 starts a new one), puts the new <item> first,
and writes the result to --out. Refuses a build number the feed already has.

  appcast.py --feed-url URL --title Accent --version 1.0.1 --build 3 --min-os 26.0 \
      --dmg-url URL --length 123 --signature SIG --notes RELEASE_NOTES.md --out appcast.xml
"""
import argparse
import email.utils
import html
import re
import sys
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET

SPARKLE = "http://www.andymatuschak.org/xml-namespaces/sparkle"
DC = "http://purl.org/dc/elements/1.1/"
ET.register_namespace("sparkle", SPARKLE)
ET.register_namespace("dc", DC)


def notes_html(path, version):
    """The `## <version>` section of a RELEASE_NOTES.md file, as simple HTML."""
    text = open(path, encoding="utf-8").read()
    match = re.search(rf"^##\s+{re.escape(version)}\b[^\n]*\n(.*?)(?=^##\s|\Z)", text, re.M | re.S)
    if not match or not match.group(1).strip():
        sys.exit(f"{path} has no “## {version}” section.")
    out, items = [], []
    for line in match.group(1).strip().splitlines():
        line = line.strip()
        inline = lambda s: re.sub(r"`([^`]+)`", r"<code>\1</code>", html.escape(s, quote=False))
        if line.startswith(("- ", "* ")):
            items.append(f"<li>{inline(line[2:])}</li>")
            continue
        if items:
            out.append("<ul>" + "".join(items) + "</ul>")
            items = []
        if line:
            out.append(f"<p>{inline(line)}</p>")
    if items:
        out.append("<ul>" + "".join(items) + "</ul>")
    return "\n".join(out)


def load(feed_url, title):
    try:
        with urllib.request.urlopen(urllib.request.Request(feed_url, headers={"Cache-Control": "no-cache", "User-Agent": "DMKit-release-app"})) as r:
            return ET.ElementTree(ET.fromstring(r.read()))
    except urllib.error.HTTPError as e:
        if e.code != 404:
            raise
    rss = ET.Element("rss", {"version": "2.0"})
    channel = ET.SubElement(rss, "channel")
    ET.SubElement(channel, "title").text = title
    ET.SubElement(channel, "link").text = feed_url
    ET.SubElement(channel, "language").text = "en"
    return ET.ElementTree(rss)


def main():
    p = argparse.ArgumentParser()
    for name in ("feed-url", "title", "version", "build", "min-os", "dmg-url", "length", "signature", "notes", "out"):
        p.add_argument(f"--{name}", required=True)
    a = p.parse_args()

    tree = load(a.feed_url, a.title)
    channel = tree.getroot().find("channel")
    for item in channel.findall("item"):
        if item.findtext(f"{{{SPARKLE}}}version") == a.build:
            sys.exit(f"{a.feed_url} already has build {a.build}. Raise the build number, or remove that item first.")

    item = ET.Element("item")
    ET.SubElement(item, "title").text = f"{a.title} {a.version}"
    ET.SubElement(item, "pubDate").text = email.utils.formatdate(usegmt=True)
    ET.SubElement(item, f"{{{SPARKLE}}}version").text = a.build
    ET.SubElement(item, f"{{{SPARKLE}}}shortVersionString").text = a.version
    ET.SubElement(item, f"{{{SPARKLE}}}minimumSystemVersion").text = a.min_os
    ET.SubElement(item, "description").text = "@@RELEASE_NOTES@@"
    ET.SubElement(item, "enclosure", {
        "url": a.dmg_url,
        "length": a.length,
        "type": "application/octet-stream",
        f"{{{SPARKLE}}}edSignature": a.signature,
    })

    # The newest item goes first, after the channel's own elements.
    first = next((i for i, child in enumerate(channel) if child.tag == "item"), len(channel))
    channel.insert(first, item)
    ET.indent(tree, space="  ")
    xml = ET.tostring(tree.getroot(), encoding="unicode", xml_declaration=False)
    xml = xml.replace("@@RELEASE_NOTES@@", f"<![CDATA[\n{notes_html(a.notes, a.version)}\n]]>")
    with open(a.out, "w", encoding="utf-8") as f:
        f.write('<?xml version="1.0" encoding="utf-8"?>\n' + xml + "\n")


if __name__ == "__main__":
    main()
