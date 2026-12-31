# Architecture

Constellia a quatre parties. Des outils en Python préparent les données et entraînent le modèle
sur un ordinateur, l'application Flutter reconnaît le ciel sur le téléphone, le serveur en Go
garde les observations partagées dans MongoDB, et le site en Svelte présente le projet.

```mermaid
flowchart LR
    subgraph computer["Ordinateur (Python)"]
        catalog["catalog/<br>étoiles d'Hipparcos"]
        mapping["mapping/<br>dessins de 12 constellations"]
        dataset["dataset/<br>20 000 cartes du ciel générées"]
        training["training/<br>YOLO11n, Google Colab"]
        identification["identification/<br>nomme chaque étoile"]
        catalog --> dataset
        mapping --> dataset
        dataset --> training
        catalog --> identification
        mapping --> identification
    end
    subgraph phone["Téléphone (Flutter)"]
        app["app/<br>photo, reconnaissance, résultat"]
    end
    site["site/<br>site web (Svelte)"]
    server["server/<br>observations partagées (Go, MongoDB)"]
    training -- "best.tflite" --> app
    catalog -- "stars.csv" --> app
    mapping -- "constellations.json" --> app
    app -- "observations" --> server
```

## La reconnaissance sur le téléphone

Tout se passe sur le téléphone, sans réseau.

```mermaid
flowchart TD
    photo["Photo<br>de la galerie"] --> detection["Détection des étoiles<br>photo réduite à 1024 px"]
    detection --> starmap["Carte des étoiles<br>un point blanc par étoile, 640 x 640"]
    starmap --> yolo["YOLO11n, TensorFlow Lite<br>un cadre et un score par constellation"]
    yolo --> fit["Calage du dessin<br>dans le cadre, sur les étoiles détectées"]
    fit --> orientation["Orientation de l'appareil<br>focale et rotation"]
    orientation --> naming["Nommage<br>chaque étoile du catalogue qui tombe sur la photo"]
    naming --> result["Écran du résultat<br>lignes, noms, tableau des étoiles"]
```

## Pourquoi ces choix

- **YOLO voit une carte des étoiles, pas la photo.** Nous n'avons pas des milliers de photos du
  ciel annotées, mais nous pouvons dessiner des milliers de cartes à partir du catalogue, avec le
  cadre exact de chaque constellation. Une vraie photo est transformée en carte du même genre,
  donc YOLO voit le même type d'image à l'entraînement et sur le téléphone.
- **La géométrie après YOLO.** YOLO donne seulement un cadre. Caler le dessin de la constellation
  sur les étoiles de la photo donne l'orientation de l'appareil, puis le nom de chaque étoile, et
  écarte les cadres où les étoiles ne tombent pas sur le dessin.
- **TensorFlow Lite sur le téléphone.** Le modèle pèse 10,6 Mo et fonctionne sans réseau.
- **Flutter.** Un seul code pour Android et pour le navigateur.
- **MongoDB pour les observations.** Une observation est un seul document (auteur, date,
  constellations, photo), sans liens avec d'autres tables. Une base NoSQL suffit, et elle accepte
  un champ de plus sans rien changer aux anciennes observations.

## Cas d'utilisation

Ce que l'on peut faire avec l'application. Les cas en pointillés sont prévus pour la version
finale, en janvier.

```mermaid
flowchart LR
    observer(("Observateur"))
    subgraph app["Application Constellia"]
        take(["Prendre une photo du ciel"])
        pick(["Choisir une photo de la galerie"])
        example(["Voir un exemple"])
        live(["Viser le ciel en direct"])
        recognize(["Reconnaître les constellations"])
        name(["Nommer les étoiles"])
        card(["Ouvrir la fiche d'une étoile"])
        share(["Partager la photo annotée"])
        history(["Revoir ses observations"])
        publish(["Publier une observation"])
        community(["Voir les observations des autres"])
        account(["Créer un compte et se connecter"])
    end
    server(("Serveur Constellia"))

    observer --- take
    observer --- pick
    observer --- example
    observer --- live
    observer --- history
    observer --- community
    observer --- account
    take -. "«include»" .-> recognize
    pick -. "«include»" .-> recognize
    live -. "«include»" .-> recognize
    recognize -. "«include»" .-> name
    card -. "«extend»" .-> name
    share -. "«extend»" .-> recognize
    publish -. "«extend»" .-> recognize
    publish -. "«include»" .-> account
    publish --- server
    community --- server
    account --- server

    classDef planned stroke-dasharray: 5 5
    class live,history,publish,community,account planned
```
