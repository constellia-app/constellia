<p align="center">
  <img src="docs/assets/logo.svg" alt="Constellia" width="420">
</p>

<p align="center">
  <em>Recognising constellations from a photo of the night sky.</em>
</p>

<p align="center">
  <img src="docs/assets/hq.png" alt="Night sky with constellations" width="100%">
</p>

---

## About

Constellia is a mobile application that identifies the constellations present in
a photograph of the night sky.

The website: [constellia.org](https://constellia.org) ([how it is published](docs/site.md)).

## How it works

The photo is turned into a map of its stars, a YOLO model finds the constellations on the map,
then their drawing is fitted on the stars to name every star of the photo. The Python tools do
the whole chain, and the app is getting the same steps in Dart so that everything runs on the
phone, without network. See [the architecture](docs/architecture.md) and
[the model and its limits](docs/model.md).

## Run it

The Python tools need Python 3.12 or newer.

```bash
pip install numpy opencv-python ultralytics skyfield
```

| Step | Command |
|---|---|
| Download the star catalogue | `python catalog/star_catalog.py` |
| Write the data of the app | `python catalog/export_for_app.py` then `python mapping/export_constellations.py` |
| Draw the 20,000 training maps | `python dataset/generate_dataset.py` |
| Train YOLO, on Google Colab | `python training/train_yolo.py` |
| Name the stars of our photos | `python identification/identify.py` |

The app needs Flutter, the website Node.js.

```bash
cd app && flutter pub get && flutter run
```

```bash
cd site && npm ci && npm run dev
```

## Project tracking

- [Weekly progress reports](https://drive.google.com/drive/folders/1IVzTJYrK2hULdZw-JGjekjiIKJOGZqGF?usp=drive_link)

## Team

SAÉ 5.Real.01 Développement avancé - BUT Informatique, 3rd year,
University of Lorraine.

**Mikail Tok** · **Hugo Pecoraro** · **Kylian Chylak** · **Gatien Dubot**

Supervisor: Mme Lydia Boudjeloud-Assala

---

*Work in progress - started September 2026.*