# Installer Lecteur sur l'iPhone

L'appli n'est pas sur l'App Store. Codemagic la fabrique à chaque envoi sur GitHub (fichier `Lecteur.ipa`), puis Sideloadly l'installe sur ton iPhone avec ton identifiant Apple gratuit.

## Une seule fois

1. Installe **Sideloadly** depuis son site officiel, sideloadly.io.
2. Sideloadly a besoin d'**iTunes** et d'**iCloud** dans leurs versions du site d'Apple, pas celles du Microsoft Store. Au premier lancement, il indique ce qui manque et où le télécharger.
3. Branche l'iPhone au PC avec un câble, déverrouille-le et touche « Se fier à cet ordinateur ».

## Installer (ou mettre à jour)

1. Récupère la dernière version de l'appli. Claude la dépose dans `lecteur-musique/build/Lecteur.ipa`. Tu peux aussi la télécharger toi-même sur codemagic.io : ouvre le dernier build réussi, puis « Artifacts » → `Lecteur.ipa`.
2. Ouvre Sideloadly. Ton iPhone apparaît dans « iDevice ».
3. Glisse `Lecteur.ipa` sur la grosse icône IPA.
4. Dans « Apple account », tape **toi-même** ton identifiant Apple. Clique sur **Start**, puis saisis ton mot de passe Apple et le code à 6 chiffres quand Sideloadly les demande.
5. Ne change pas l'identifiant de l'appli (bundle ID) dans les options avancées. Si tu le changes, l'iPhone voit une autre appli, et tes morceaux, playlists et réglages repartent de zéro.

Une mise à jour s'installe **par-dessus** l'ancienne de la même façon : tout ce qui est dans l'appli est gardé.

## Première ouverture sur l'iPhone

1. **Réglages > Général > VPN et gestion de l'appareil** : touche ton identifiant Apple, puis « Faire confiance ».
2. **Réglages > Confidentialité et sécurité > Mode développeur** : active-le. L'iPhone redémarre et demande une confirmation. Ce menu n'apparaît qu'après la première installation par Sideloadly.
3. Ouvre **Lecteur**. Tu dois voir 4 onglets : Bibliothèque, Playlists, Découvertes et Réglages.

## Tous les 7 jours

Avec un identifiant Apple gratuit, la signature de l'appli dure 7 jours. Au-delà, l'appli refuse de s'ouvrir, mais **tes données restent sur l'iPhone**.

- **Automatique** : dans Sideloadly, active « Automatic refresh » (clic droit sur l'appli dans la liste, ou option avant Start). Le PC doit être allumé, Sideloadly ouvert en tâche de fond, et l'iPhone sur le même Wi-Fi.
- **À la main** : si l'appli ne s'ouvre plus, rebranche l'iPhone et refais « Installer » avec le même fichier. Rien n'est perdu.

Un identifiant Apple gratuit peut avoir au plus 3 applis installées de cette façon en même temps.
