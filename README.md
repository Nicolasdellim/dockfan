<p align="center">
  <img src="docs/logo.png" width="180" alt="Icône Dockfan" />
</p>

<h1 align="center">Dockfan pour Droppy</h1>
<p align="center">Vos apps, réunies dans un éventail du Dock.</p>
<p align="center">
  <a href="https://github.com/Nicolasdellim/dockfan/releases/latest">Télécharger le Droplet</a> ·
  <a href="#installation">Installation</a> ·
  <a href="#utilisation">Utilisation</a> ·
  <a href="https://github.com/Nicolasdellim/dockfan/issues">Signaler un problème</a>
</p>
<p align="center">
  <strong>Version 1.0.0</strong> · macOS 14+ · Droppy 15.3+ · Apple Silicon et Intel
</p>

Dockfan est un droplet macOS pour [Droppy](https://getdroppy.app/) qui regroupe plusieurs apps dans une seule tuile du Dock. Un clic, et les apps s'ouvrent en éventail, avec l'animation native de macOS.

<p align="center">
  <img src="docs/2-apps.png" width="100%" alt="Éditeur Dockfan : les apps d'un groupe et l'aperçu de l'éventail" />
  <br />
  <em>Créez vos groupes, organisez vos apps et prévisualisez leur éventail.</em>
</p>

## Fonctionnalités

Chaque groupe devient une vraie pile du Dock, à côté de la corbeille, affichée en éventail. Le comportement est celui de macOS : animation, fermeture, glisser-déposer. Une fois la pile placée, elle fonctionne même si Droppy est quitté.

Dockfan ajoute les réglages que macOS ne propose pas :

| Réglage | Ce que vous pouvez faire |
| --- | --- |
| **Icône du Dock** | Plusieurs apps sur un fond de couleur, l'icône d'une seule app, une photo, un dossier ou la pile d'apps classique. |
| **Ordre des apps** | Glisser pour réordonner, ou trier par nom. La première app s'ouvre au plus près du Dock. |
| **Noms des apps** | Afficher ou masquer l'extension « .app ». |
| **Nom du groupe** | Renommer un groupe d'un double-clic et mettre à jour le nom de sa pile dans le Dock. |
| **Accès au dossier** | Afficher le dossier du groupe dans le Finder. |
| **Raccourcis clavier** | Attribuer un raccourci par groupe pour ouvrir sa vraie pile du Dock. |
| **Suggestions de groupes** | Partir des suites déjà installées : Adobe, Microsoft Office, iWork, navigateurs ou utilitaires. |

<p align="center">
  <img src="docs/7-icon.png" width="100%" alt="Choix de l'icône du groupe dans le Dock" />
  <br />
  <em>Une icône personnalisée pour chaque groupe.</em>
</p>

**Limites de l'éventail natif :** la taille des icônes, l'espacement et l'affichage des noms dans l'éventail ne sont pas réglables.

## Installation

**Prérequis :** macOS 14 ou plus récent et [Droppy](https://getdroppy.app/) 15.3 ou plus récent. Le bundle est universel Apple Silicon / Intel ; l'interface est disponible en anglais et en français.

1. Télécharger **Dockfan-1.0.0.droplet.zip** depuis les [releases](https://github.com/Nicolasdellim/dockfan/releases/latest), puis décompresser l'archive.
2. Dans Droppy → Réglages → Droplet Store → Local droplets, importer `Dockfan.droplet` et approuver le build.
3. Quitter puis relancer Droppy si une ancienne version était déjà chargée.
4. Pour les raccourcis clavier : autoriser Droppy dans Réglages Système → Confidentialité et sécurité → Accessibilité.

## Utilisation

1. Dans Droppy → Réglages → Dockfan, cliquer sur **Ouvrir Dockfan**.
2. Cliquer sur **Créer un groupe**, ou partir d'une suggestion.
3. Ajouter des apps avec **Ajouter des apps** ou en les glissant depuis le Finder, puis les réordonner.
4. Choisir l'icône dans l'onglet **Icône**, et le reste dans **Options**.
5. Cliquer sur **Ajouter au Dock**. Le Dock se recharge environ une seconde.

Les apps ajoutées, retirées ou réordonnées apparaissent tout de suite dans une pile déjà placée. Un nouveau nom ou une nouvelle icône s'applique avec **Appliquer au Dock**. Pour retirer une pile, utiliser **Retirer du Dock** ou la sortir du Dock comme d'habitude.

<p align="center">
  <img src="docs/3-options.png" width="100%" alt="Onglet Options de Dockfan" />
  <br />
  <em>Les options d'ordre, de noms et de raccourci clavier du groupe.</em>
</p>

## Confidentialité

- **global-shortcuts** : raccourcis clavier optionnels, un par groupe.
- **accessibility** : utilisée seulement par ces raccourcis, pour ouvrir la pile du Dock correspondante.
- Les groupes sont stockés dans le dossier de Dockfan, dans le conteneur de Droppy : un fichier `groups.json` et un dossier d'alias Finder par groupe, que le Dock affiche.
- Pour placer une pile, Dockfan modifie les préférences du Dock (`com.apple.dock`, `persistent-others`) puis relance le Dock. Une copie de ces préférences est gardée avant chaque changement (les dix dernières).
- Aucun accès réseau. Rien ne quitte le Mac.

## Construction

<details>
<summary>Compiler et valider le Droplet depuis les sources</summary>

**Outils requis :** macOS 14+, Xcode 26 / Swift 6.2+, Droppy 15.3+, DroppyKit 1.22+.

Cloner [DroppyKit](https://gitlab.com/droppyformac1/droppykit) puis, depuis ce dossier :

```sh
/path/to/droppykit/Scripts/droppykit build
/path/to/droppykit/Scripts/droppykit validate
```

Le bundle universel Apple Silicon / Intel est lié au framework DroppyKit fourni par Droppy.

</details>

## Contribuer

Les signalements et propositions sont les bienvenus. Pour un bug, indiquez les versions de macOS et de Droppy, les étapes pour le reproduire et le résultat attendu. Les modifications de code peuvent être proposées par pull request.

## Contributeurs

- **Nicolas Delli Muti** ([Vision Studio](https://vision-studio.be)) : idée, design, retours et validation.
- **Claude Code (Anthropic)** : développement, tests et documentation, en collaboration avec Nicolas.

## Licence

[MIT](LICENSE). Droppy et DroppyKit sont des projets distincts, soumis à leurs propres licences. Ce projet communautaire est indépendant de Droppy.
