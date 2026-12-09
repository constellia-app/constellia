# Architecture

Constellia has three parts. Python tools prepare the data and train the model on a computer,
the Flutter app recognises the sky on the phone, and the Svelte website presents the project.

```mermaid
flowchart LR
    subgraph computer["Computer (Python)"]
        catalog["catalog/<br>Hipparcos stars"]
        mapping["mapping/<br>12 constellation drawings"]
        dataset["dataset/<br>20,000 generated sky maps"]
        training["training/<br>YOLO11n, Google Colab"]
        identification["identification/<br>names every star"]
        catalog --> dataset
        mapping --> dataset
        dataset --> training
        catalog --> identification
        mapping --> identification
    end
    subgraph phone["Phone (Flutter)"]
        app["app/<br>photo, recognition, result"]
    end
    site["site/<br>website (Svelte)"]
    training -- "best.tflite" --> app
    catalog -- "stars.csv" --> app
    mapping -- "constellations.json" --> app
```

## Recognition on the phone

Everything runs on the phone, without network.

```mermaid
flowchart TD
    photo["Photo<br>from the gallery"] --> detection["Star detection<br>photo reduced to 1024 px"]
    detection --> starmap["Star map<br>one white point per star, 640 x 640"]
    starmap --> yolo["YOLO11n, TensorFlow Lite<br>a box and a score per constellation"]
    yolo --> fit["Fitting the drawing<br>in the box, on the detected stars"]
    fit --> orientation["Camera orientation<br>focal length and rotation"]
    orientation --> naming["Naming<br>every catalogue star that falls on the photo"]
    naming --> result["Result screen<br>lines, names, table of the stars"]
```

## Why these choices

- **YOLO sees a star map, not the photo.** We do not have thousands of annotated photos of the
  sky, but we can draw thousands of maps from the catalogue, with the exact box of each
  constellation. A real photo is turned into the same kind of map, so YOLO sees the same kind of
  image when training and on the phone.
- **Geometry after YOLO.** YOLO only gives a box. Fitting the drawing of the constellation on the
  stars of the photo gives the orientation of the camera, then the name of every star, and it
  rejects the boxes where the stars do not fall on the drawing.
- **TensorFlow Lite on the phone.** The model weighs 10.6 MB and runs without network.
- **Flutter.** One code for Android and for the browser, where the website shows an example.
- **The slow steps run outside the interface thread** (Dart isolates), so the app stays fluid
  during an analysis.
