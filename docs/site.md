# Le site

Le site présente l'application : comment elle marche, ses écrans, les 12 constellations qu'elle
connaît et des conseils pour la photo. Il est fait avec Svelte et Vite, dans `site/`, et il est en
ligne sur https://constellia.org.

## Le lancer sur un ordinateur

    cd site
    npm ci
    npm run dev

## La mise en ligne

À chaque fusion dans `master` qui change `site/`, le workflow `.github/workflows/website.yml`
construit le site et le publie sur GitHub Pages. Il peut aussi être lancé à la main, dans
l'onglet Actions.

Les réglages, à faire une seule fois :

1. Dans le dépôt, Settings, Pages, Source : « GitHub Actions ».
2. Chez le fournisseur du nom de domaine, les enregistrements DNS de `constellia.org` :

| Type | Nom | Valeur |
|---|---|---|
| A | @ | 185.199.108.153 |
| A | @ | 185.199.109.153 |
| A | @ | 185.199.110.153 |
| A | @ | 185.199.111.153 |
| AAAA | @ | 2606:50c0:8000::153 |
| AAAA | @ | 2606:50c0:8001::153 |
| AAAA | @ | 2606:50c0:8002::153 |
| AAAA | @ | 2606:50c0:8003::153 |
| CNAME | www | constellia-app.github.io |

3. Dans Settings, Pages, Custom domain : `constellia.org`. Quand GitHub a vérifié le DNS, cocher
   Enforce HTTPS.
4. Pour que personne d'autre ne puisse utiliser le domaine : dans les réglages de l'organisation,
   Pages, ajouter `constellia.org` et créer l'enregistrement TXT que GitHub demande.

Sans le nom de domaine, le site est à https://constellia-app.github.io/constellia/. Les images
passent par `import.meta.env.BASE_URL`, donc le site marche aussi dans ce sous-dossier.
