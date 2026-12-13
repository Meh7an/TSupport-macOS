import argparse
import email.utils
import sys
import xml.etree.ElementTree as ElementTree
from xml.sax.saxutils import escape, quoteattr

SPARKLE = "http://www.andymatuschak.org/xml-namespaces/sparkle"
TRAILER = b"<!-- sparkle-signatures:\n"


def feed(title, build, version, url, length, ed_signature, minimum, notes):
    description = "<br>".join(line for line in notes.strip().splitlines())
    attributes = [
        ("sparkle:version", str(build)),
        ("sparkle:shortVersionString", version),
        ("sparkle:edSignature", ed_signature),
        ("url", url),
        ("length", str(length)),
        ("type", "application/octet-stream"),
    ]
    enclosure = " ".join("%s=%s" % (name, quoteattr(value)) for name, value in attributes)
    lines = [
        '<?xml version="1.0" encoding="utf-8"?>',
        '<rss version="2.0" xmlns:sparkle="%s" xmlns:dc="http://purl.org/dc/elements/1.1/">' % SPARKLE,
        "<channel>",
        "<title>%s</title>" % escape(title),
        "<item>",
        "<title>%s</title>" % escape("%s (%s)" % (version, build)),
        "<description>%s</description>" % escape(description),
        "<pubDate>%s</pubDate>" % email.utils.formatdate(localtime=False),
        "<enclosure %s/>" % enclosure,
        "<sparkle:minimumSystemVersion>%s</sparkle:minimumSystemVersion>" % escape(minimum),
        "</item>",
        "</channel>",
        "</rss>",
    ]
    return "\n".join(lines) + "\n"


def latest(data):
    marker = data.rfind(TRAILER)
    if marker >= 0:
        data = data[:marker]
    root = ElementTree.fromstring(data)
    builds = [0]
    for enclosure in root.iter("enclosure"):
        value = enclosure.get("{%s}version" % SPARKLE, "")
        if value.isdigit():
            builds.append(int(value))
    return max(builds)


def main():
    parser = argparse.ArgumentParser()
    commands = parser.add_subparsers(dest="command", required=True)
    item = commands.add_parser("item")
    item.add_argument("--title", default="TSupport")
    item.add_argument("--build", required=True)
    item.add_argument("--version", required=True)
    item.add_argument("--url", required=True)
    item.add_argument("--length", required=True, type=int)
    item.add_argument("--ed-signature", required=True)
    item.add_argument("--minimum-system", required=True)
    item.add_argument("--notes", default="")
    newest = commands.add_parser("latest")
    newest.add_argument("feed")
    arguments = parser.parse_args()
    if arguments.command == "latest":
        with open(arguments.feed, "rb") as handle:
            print(latest(handle.read()))
        return
    notes = ""
    if arguments.notes:
        with open(arguments.notes, encoding="utf-8") as handle:
            notes = handle.read()
    sys.stdout.write(feed(arguments.title, arguments.build, arguments.version, arguments.url, arguments.length,
                          arguments.ed_signature, arguments.minimum_system, notes))


if __name__ == "__main__":
    main()
