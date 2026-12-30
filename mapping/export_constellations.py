from pathlib import Path
import json
from constellations import EXTRA_FIGURES, FIGURES

FOLDER = Path(__file__).parent
OUTPUT = FOLDER.parent / "app" / "assets" / "constellations.json"

# writes the constellations in a JSON file for the app, in the order of the YOLO classes
def main():
    constellations = []
    for number, (name, lines) in enumerate(FIGURES.items()):
        constellations.append({"name": name, "yolo_class": number, "lines": [list(line) for line in lines]})
    for name, lines in EXTRA_FIGURES.items():
        constellations.append({"name": name, "yolo_class": None, "lines": [list(line) for line in lines]})
    with open(OUTPUT, "w", encoding="utf-8") as file:
        json.dump({"constellations": constellations}, file, indent=2)
        file.write("\n")
    print(str(len(constellations))+" constellations saved in "+str(OUTPUT))

if __name__ == "__main__":
    main()
