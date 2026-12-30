# Le serveur des observations

Le serveur garde les observations partagées par les utilisateurs de l'application : l'auteur, la
date, les constellations trouvées, le nombre d'étoiles nommées et la photo annotée. Il est écrit
en Go (`server/`) et les enregistre dans MongoDB, une base NoSQL. Chaque observation est un
document, avec sa photo.

## Le lancer sur un ordinateur

Avec Docker, le serveur et MongoDB ensemble :

    cd server
    docker compose up --build

Le serveur répond sur http://localhost:8080 et MongoDB sur le port 27017. Les observations
restent dans le volume `observations` quand on arrête.

Sans Docker, avec Go 1.25 et un MongoDB déjà lancé :

    cd server
    MONGODB_URI=mongodb://localhost:27017 go run .

## L'API

| Méthode | Chemin | Rôle |
|---|---|---|
| GET | `/api/health` | répond `ok` |
| GET | `/api/observations` | les 50 dernières observations, de la plus récente à la plus ancienne, sans les photos |
| POST | `/api/observations` | partage une observation (formulaire ci-dessous) |
| GET | `/api/observations/{id}/photo` | la photo d'une observation, en JPEG |

Le formulaire du POST (`multipart/form-data`) a un champ `author` (1 à 40 caractères), un champ
`constellation` par constellation trouvée (1 à 20), `stars`, le nombre d'étoiles nommées, et
`photo`, un JPEG de 2 Mo au plus. Une observation dans la liste :

```json
{
  "id": "6b28d5e6b1f7a3759944d360",
  "author": "Mikail",
  "date": "2026-12-26T19:31:50.798Z",
  "constellations": ["Aquila", "Lyra", "Delphinus"],
  "stars": 23
}
```

## Les réglages

| Variable | Par défaut |
|---|---|
| `MONGODB_URI` | `mongodb://localhost:27017` |
| `MONGODB_DATABASE` | `constellia` |
| `PORT` | `8080` |
