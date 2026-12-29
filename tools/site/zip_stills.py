"""Zips the website's full-size stills for the press kit (Git Bash on Windows has no `zip`). Usage: python tools/site/zip_stills.py site/media"""
import glob
import os
import re
import sys
import zipfile

out = sys.argv[1]
with zipfile.ZipFile(f"{out}/evoshard-screenshots.zip", "w") as z:
    for f in sorted(glob.glob(f"{out}/*.jpg")):
        if not re.search(r"-960|^og|^hero|^trailer", os.path.basename(f)):
            z.write(f, os.path.basename(f))
