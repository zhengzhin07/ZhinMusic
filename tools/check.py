"""Validate a source handoff using only the Python standard library."""
from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parents[1]
src = root / "ZhinOne"
build = (src / "ci/build.sh").read_text()
make = (src / "Makefile").read_text()
for file in ["Engine.m", "Menu.m", "Preferences.m", "Lyrics.m", "Features.m", "Tweak.x", "Themes/Design.m", "Themes/Glass.m"]:
    assert (src / file).stat().st_size, file
    assert file in make and (file in build or (file.startswith("Themes/") and "Themes/*.m" in build)), file
assert "MediaPlayer" in make and "MediaPlayer" in build
assert (src / "Tweak.x").read_text().count("%ctor") == 1
for ref in ET.parse(root / "ZhinMusic.xcworkspace/contents.xcworkspacedata").iter("FileRef"):
    assert (root / ref.attrib["location"].split(":",1)[1]).is_file(), ref.attrib
subprocess.run(["bash", "-n", str(src / "ci/build.sh")],check=True)
subprocess.run(["make", "-n", "device", "test"],cwd=root,check=True)
print("Source layout and script syntax OK. This check does not compile or run iOS code.")
