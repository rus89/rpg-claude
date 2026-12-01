#!/usr/bin/env python3
# ABOUTME: Renders the GeoAgro icon source and Android adaptive layers.
# ABOUTME: Refreshes platform launcher assets through flutter_launcher_icons.

from pathlib import Path
import subprocess
import xml.etree.ElementTree as ET

root = Path(__file__).resolve().parent.parent
icons = root / "assets/icon"
ET.register_namespace("", "http://www.w3.org/2000/svg")
source = ET.parse(icons / "app_icon.svg")

subprocess.run([
    "rsvg-convert", "-w", "1024", "-h", "1024",
    "-o", str(icons / "app_icon.png"), str(icons / "app_icon.svg"),
], check=True)

for name, monochrome in [("adaptive_foreground", False), ("adaptive_monochrome", True)]:
    svg = ET.fromstring(ET.tostring(source.getroot()))
    svg.set("viewBox", "0 0 108 108")
    svg.remove(svg.find(".//*[@id='background']"))
    mark = svg.find(".//*[@id='mark']")
    # The launcher reveals the central 72 dp of the 108 dp adaptive layer.
    mark.set("transform", "translate(18 18) scale(0.72)")
    if monochrome:
        for path in mark:
            path.set("fill", "#FFFFFF")
    layer = icons / f"{name}.svg"
    ET.ElementTree(svg).write(layer, encoding="unicode")
    subprocess.run([
        "rsvg-convert", "-w", "432", "-h", "432",
        "-o", str(icons / f"{name}.png"), str(layer),
    ], check=True)

project = root / "ios/Runner.xcodeproj/project.pbxproj"
project_settings = project.read_text()
try:
    subprocess.run(["dart", "run", "flutter_launcher_icons"], cwd=root, check=True)
finally:
    # The icon catalog is already named AppIcon; preserve Xcode build settings.
    project.write_text(project_settings)
