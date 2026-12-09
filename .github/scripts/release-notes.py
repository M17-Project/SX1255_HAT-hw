#!/usr/bin/env python3
# SPDX-License-Identifier: CC-BY-NC-SA-4.0
"""Release text of a tag: the manual of the revision (docs/TAG.md) with
absolute links, then the text that the release workflow made (renders,
files, changes).

    release-notes.py TAG REPOSITORY OLD_NOTES_FILE > NEW_NOTES_FILE

Without docs/TAG.md the old text stays as it is."""
import os
import re
import sys

tag, repo, old_file = sys.argv[1:4]
old = open(old_file, encoding="utf-8").read()
manual = os.path.join("docs", tag + ".md")
if not os.path.exists(manual):
    sys.stdout.write(old)
    sys.exit(0)
text = open(manual, encoding="utf-8").read()
blob = "https://github.com/%s/blob/%s/" % (repo, tag)
raw = "https://raw.githubusercontent.com/%s/%s/" % (repo, tag)


def absolute(m):
    """A relative link of docs/TAG.md as a link at the tag: pictures from
    raw.githubusercontent.com, other files on github.com."""
    bang, label, target = m.group(1), m.group(2), m.group(3)
    if re.match(r"^[a-z]+:|^#", target):
        return m.group(0)
    path = os.path.normpath(os.path.join("docs", target.split("#")[0]))
    anchor = "#" + target.split("#", 1)[1] if "#" in target else ""
    return "%s[%s](%s%s%s)" % (bang, label, raw if bang else blob, path, anchor)


text = re.sub(r"(!?)\[([^\]]*)\]\(([^)\s]+)\)", absolute, text)
# the title of the manual is the title of the release
text = re.sub(r"\A# [^\n]*\n+", "", text)
sys.stdout.write(text.rstrip("\n") + "\n\n---\n\n" + old)
