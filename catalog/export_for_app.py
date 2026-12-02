from pathlib import Path
import csv
from skyfield.api import load_constellation_map, load_constellation_names, position_of_radec
from star_catalog import OUTPUT as CATALOG

FOLDER = Path(__file__).parent
APP_STARS = FOLDER.parent / "app" / "assets" / "stars.csv"

# the names of the stars of our constellation drawings, by Hipparcos number
NAMES: dict[int, str] = {
    677: "Alpheratz", 746: "Caph", 1067: "Algenib", 3092: "Delta Andromedae",
    3179: "Schedar", 4427: "Gamma Cassiopeiae", 5447: "Mirach", 6686: "Ruchbah",
    8886: "Segin", 9640: "Almach", 11767: "Polaris", 14576: "Algol",
    15863: "Mirfak", 18246: "Zeta Persei", 18532: "Epsilon Persei", 20205: "Gamma Tauri",
    21421: "Aldebaran", 24436: "Rigel", 25336: "Bellatrix", 25428: "Elnath",
    25930: "Mintaka", 26207: "Meissa", 26311: "Alnilam", 26727: "Alnitak",
    27366: "Saiph", 27989: "Betelgeuse", 49669: "Regulus", 50583: "Algieba",
    53910: "Merak", 54061: "Dubhe", 54872: "Zosma", 57632: "Denebola",
    58001: "Phecda", 59774: "Megrez", 62956: "Alioth", 65378: "Mizar",
    67301: "Alkaid", 72607: "Kochab", 75097: "Pherkad", 77055: "Zeta Ursae Minoris",
    79822: "Eta Ursae Minoris", 82080: "Epsilon Ursae Minoris", 85822: "Delta Ursae Minoris", 91262: "Vega",
    92420: "Sheliak", 93194: "Sulafat", 95947: "Albireo", 97165: "Delta Cygni",
    97278: "Tarazed", 97649: "Altair", 98036: "Alshain", 100453: "Sadr",
    102098: "Deneb", 102488: "Epsilon Cygni", 107315: "Enif", 113881: "Scheat",
    113963: "Markab", 63125: "Cor Caroli",
    # and the brightest stars of the sky
    32349: "Sirius", 30438: "Canopus", 69673: "Arcturus", 71683: "Rigil Kentaurus",
    24608: "Capella", 37279: "Procyon", 7588: "Achernar", 68702: "Hadar",
    60718: "Acrux", 65474: "Spica", 80763: "Antares", 37826: "Pollux",
    113368: "Fomalhaut", 62434: "Mimosa", 71681: "Toliman", 33579: "Adhara",
    36850: "Castor", 61084: "Gacrux",
}

# writes the catalogue for the app, with the name and the constellation of each star
def main():
    constellation_at = load_constellation_map() # the official borders of the constellations
    full_names = dict(load_constellation_names())
    with open(CATALOG, encoding="utf-8") as file:
        stars = list(csv.DictReader(file))
    with open(APP_STARS, "w", newline="", encoding="utf-8") as file:
        writer = csv.writer(file, lineterminator="\n")
        writer.writerow(["hip", "ra_deg", "dec_deg", "magnitude", "name", "constellation"])
        for star in stars:
            position = position_of_radec(float(star["ra_deg"]) / 15, float(star["dec_deg"]))
            name = NAMES.get(int(star["hip"]), "")
            writer.writerow([star["hip"], star["ra_deg"], star["dec_deg"], star["magnitude"], name,
                             full_names[constellation_at(position)]])
    print(str(len(stars))+" stars saved in "+str(APP_STARS))

if __name__ == "__main__":
    main()
