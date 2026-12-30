# Le modèle et ses données

## Ce que voit YOLO

YOLO ne voit jamais une vraie photo. La photo est d'abord transformée en carte des étoiles, un
carré noir de 640 x 640 pixels avec un point blanc par étoile détectée (`dataset/star_map.py`).
C'est pour cela que nous avons pu l'entraîner sans photos du ciel annotées.

## Le dataset

`dataset/generate_dataset.py` dessine les cartes à partir du catalogue Hipparcos (`catalog/`), avec
les étoiles visibles à l'œil nu (magnitude 6,5 au plus).

- L'appareil vise un endroit au hasard du ciel visible depuis la France, une fois sur deux une
  étoile de nos dessins, avec une rotation au hasard et un champ de vision entre 40 et 80 degrés,
  comme un téléphone.
- Chaque carte garde entre 10 et 80 des étoiles les plus brillantes, et reçoit jusqu'à 10 faux
  points (bruit, bords de nuages, lampadaires).
- Une constellation reçoit un cadre quand au moins 3 de ses étoiles et plus de la moitié de son
  dessin sont sur la carte. Le cadre est exact, puisque nous savons où est chaque étoile.
- 20 000 cartes, 85 % pour l'entraînement et 15 % pour le vérifier.

## L'entraînement

`training/train_yolo.py`, sur Google Colab avec un GPU. Nous partons de YOLO11n, le plus petit
YOLO, déjà entraîné sur des photos de tous les jours, et nous l'entraînons en 50 passages sur
toutes les cartes (images de 640 px, lots de 32). Les cartes ne sont jamais retournées en miroir
ni collées quatre par quatre, car une constellation en miroir n'existe pas dans le ciel. Le modèle
est exporté en TensorFlow Lite pour le téléphone (`models/best.tflite`, 10,6 Mo).

## Les résultats sur nos photos

Sur nos deux photos de la Grande Ourse, YOLO la trouve avec 98 % de confiance, et
l'identification nomme 7 étoiles sur chaque photo (`identification/identify.py`). Sur 200 ciels
générés, l'identification répond dans 161 cas, et 95 % des étoiles sont bien nommées quand elle
répond (`identification/test_identification.py`).

## Ajouter une constellation sans réentraîner

YOLO ne connaît que 12 constellations, mais l'application peut en placer d'autres sur la photo.
Quand YOLO trouve une constellation qu'il connaît, la géométrie donne l'orientation de l'appareil,
et avec elle la place de chaque constellation de `app/assets/constellations.json` sur la photo.
Ajouter une constellation, c'est donc seulement ajouter son dessin.

1. Ajouter ses lignes, entre deux numéros Hipparcos, dans `EXTRA_FIGURES` de
   `mapping/constellations.py` (pas dans `FIGURES`, qui donne les classes de YOLO).
2. Lancer `python mapping/export_constellations.py`. Le fichier de l'application est réécrit, et
   la nouvelle constellation n'a pas de classe YOLO (`"yolo_class": null`).
3. Ajouter son nom en français dans `app/lib/constellation_names.dart`.

Le Bouvier et le Dauphin sont ajoutés de cette façon.

## Les limites

- **12 constellations cherchées par YOLO**, celles sur lesquelles il a été entraîné. Une
  constellation ajoutée sans réentraîner, comme le Bouvier, est dessinée seulement quand une de
  ces 12 est aussi sur la photo et donne l'orientation de l'appareil.
- **Des cartes générées seulement.** Le modèle n'a jamais vu de vraie photo pendant son
  entraînement. Il peut voir une constellation dans des points qui ne sont pas des étoiles, comme
  une rangée de lampadaires. La géométrie rejette alors le cadre, parce que les étoiles ne
  tombent pas sur le dessin.
- **La photo doit montrer assez d'étoiles.** Il faut au moins 3 étoiles et plus de la moitié du
  dessin. Une photo floue, un ciel trop clair ou des nuages peuvent les cacher.
- **L'heure et le lieu ne sont pas utilisés.** C'est une force, la photo suffit, mais nous ne
  pouvons pas non plus vérifier le résultat avec le ciel de ce soir-là.
