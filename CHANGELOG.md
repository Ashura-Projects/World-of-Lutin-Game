# Journal des versions

## 1.6.1 — Dormir dans son lit, affectation des pièces (2026-12-03)
- **Les lutins dorment dans leur lit** la nuit (couchés sur le matelas, à deux côte à côte dans un lit double),
  plus à côté.
- **Affecter une pièce** (Villages › Pièces) : choisir un rôle (garnison, chambre, salle du trône, cuisine…) puis
  « Toucher la pièce sur la carte », ou le menu « Affectation » de chaque pièce. La pièce ne prend ce rôle que
  lorsque ses prérequis sont réunis ; avant, elle est « en préparation » et le détail dit ce qui manque, avec
  « Poser les meubles qui manquent » (ouvre Construire › Pièces sur ce rôle). « Automatique » revient au type
  selon les objets. Une pièce vide affectée apparaît aussi dans la liste.
- **Fiche d'un meuble** : la pièce où il se trouve et « Gérer la pièce ».
- Anciennes sauvegardes compatibles.

## 1.6.0 — Menus rangés, textures réalistes, échelles, échafaudages, toits revêtus (2026-12-03)
- **Menus déroulants** : métier d'un lutin (fiche, Habitants, Lutins), forme des blocs (escalier, pentes,
  fenêtres…), vitesse, catégories ; plus de tours complets à force d'appuyer.
- **Un seul menu à la fois** : en ouvrir un ferme celui qui était ouvert ; aucun menu ne déborde sur les barres,
  la colonne de la caméra ou le joystick (contrôle automatique de toutes les fenêtres) ; Carte, Couches et
  Paramètres espacés.
- **Menus rapides sur le côté** (comme Construire) : Terrain, Récolter, Zones et ordres d'un lutin, avec leurs
  choix en menus déroulants ; la fiche du lutin s'ouvre à côté.
- **Villages** réorganisés : onglets Village, Pièces, Habitants, Ateliers ; sections repliables, tableaux en
  colonnes. **Pièces détaillées** : chaque pièce sur sa ligne (taille, lits, occupants, moral), dépliable :
  objets, ce qu'elle demande (✓ / ✗), bonus, décoration, et ce qu'elle pourrait devenir.
- **Gestion › Ateliers** : un atelier par section, ouvriers (ajouter / retirer), affectation et commandes en
  menus déroulants. **Militaire** : tableau défilant.
- **Unités** : menu aéré en sections (en-tête, équipement, entraînement, rôles, soldats) ; ajouter ou retirer
  des lutins, niveau et XP de combat, qualités, PV, barre d'XP du Commandement, dissoudre l'unité.
- **Sélection de groupe** (⬚ dans la colonne de droite) : glisser le doigt pour entourer des lutins, puis les
  envoyer ensemble, les faire rentrer, explorer ou former une unité.
- **Échelles** (Construire › Façade) : contre un mur, elles s'allongent seules jusqu'au sol et au-dessus du
  mur ; les lutins y montent et descendent (puits, fosses, étages).
- **Échafaudages** (Blocs › Charpente) : on y grimpe et on marche dessus ; démontés en un instant.
- **Textures réalistes** (64 px, comme un pack de textures) pour tous les blocs, et **19 nouveaux blocs** :
  planches sombres et claires, rondins sombres, colombages, torchis, enduit, moellons, briques blanches et
  sombres, grès, marbre, pierre moussue, tuiles, ardoises, bardeaux, dalles, parquet, tomettes. Blocs rangés par
  familles : Bois, Charpente, Maçonnerie, Toiture, Sols intérieurs, Terre.
- **Revêtements de toit** (Toiture › Revêtement : OUI) : une couche de tuiles, d'ardoises, de bardeaux ou de
  chaume sur le dessus (ou la pente) d'un toit déjà construit ; les autres faces gardent leur matériau.
- **Décor mural** : 3 boucliers, 5 tableaux peints. **Façade** : corniche, moulure, bandeau, poutre apparente,
  console, pilastre, appui de fenêtre, volets, redents. **Déco de toit** : épi de faîtage, girouette, nid de
  cigogne, fanion, pigeonnier, lanterne.
- Aucun objet n'est un bloc gris (vérifié par un test sur toute la liste). Anciennes sauvegardes compatibles.

## 1.5.1 — Port modélisé, zone portuaire, pièce Capitainerie (2026-11-28)
- **Plus de blocs gris** : chantier naval (cale, coque en membrures, portique et palan), voilerie (auvent, table de
  coupe, voile pendue, rouleaux de toile), corderie (rouet à crochets, chevalets, torons tendus, chariot lesté),
  bitte d'amarrage (fer et aussière), grue de quai (roue de carrier, flèche, charge suspendue), capitainerie des
  ports marchands (pierre et colombages, toit de tuiles, enseigne à l'ancre).
- **Zone portuaire** (Zones › Port) : rectangles à tracer, extensible (chaque ajout doit toucher la zone), au moins
  20 % sur l'eau, au plus 50 × 50 à terre ; dessinée en bleu. Chantier naval, voilerie, corderie, bitte, grue,
  table des cartes et bureau du capitaine ne se construisent que dedans.
- **Capitainerie = une pièce** (comme la chapelle) : pièce fermée dans la zone portuaire avec au minimum une
  **table des cartes** (carte marine, compas, longue-vue, rouleaux) et un **bureau du capitaine** (tiroirs, livre
  de bord, encrier, globe, sablier, fauteuil). Elle ouvre votre port. Construire › Pièces › Capitainerie.
- Anciennes parties : une capitainerie déjà construite reste un port.

## 1.5.0 — Camp de campagne, navires, pirates, nouvelles cartes, fluidité (2026-11-28)
- **Fluidité** : la simulation va 4 fois plus vite avec beaucoup de lutins (à 30 lutins : 6,2 → 1,7 ms par
  tick ; à 100 lutins : 6,8 → 3,8 ms avec des navires en mer, mesuré sur PC) : chemins plus rapides, chemins impossibles détectés tout de
  suite, balades sans calcul, animaux plus légers. Chaque lutin, orc, cheval et animal est dessiné en 5 morceaux au
  lieu d'une trentaine ; les lutins lointains sont animés moins souvent.
- **Monter le camp** (⛺ dans la barre d'ordres d'une unité, puis toucher la zone) : l'unité y marche et bâtit
  son camp — feu au centre, tentes en cercle, torches provisoires, coffre avec des provisions — puis quartier libre
  jusqu'au prochain ordre. **Gardes** : 1 à 10 par équipe, une équipe de jour et une de nuit, postées tout autour du
  camp. **Chasseur**, **cuisinier** et **médecin** de l'unité : ils progressent en faisant leur métier.
- **Armes et armures** : épée courte et **épée longue**, **gambison, armure de cuir, cotte de mailles, armure de
  plates** (fabriquées à l'enclume, à la couture, à la tannerie ; visibles sur les soldats). Unités de chevaliers à
  l'épée longue.
- **Canon** de siège : plus puissant et plus loin que la catapulte (6 à 80 blocs), boulets et poudre noire ;
  touche aussi les navires. **Chariot** : charger à la réserve, pousser (ou atteler un cheval), décharger au camp,
  dans un navire ou à la réserve.
- **Navires** : chantier naval, pontons en demi-dalle, capitainerie, voilerie, corderie, bitte, grue de quai.
  **Concepteur** avec visionneuse (entier, coupe de côté, par couche) : frégate, galion, vaisseau de ligne
  (Man'O'War), chaloupe, caboteur, navire marchand, ou sur mesure (5 à 30 blocs, armature de 1 à 4, mâts, voiles
  carrées ou triangulaires, canons, trappes en grille de fer, pièces de la cale, hamacs, coffres, beaupré, filets,
  nid-de-pie ; coque et pont automatiques ; cabine du capitaine avec lit et table des cartes) ; coût affiché ; les
  charpentiers de marine le bâtissent sur l'eau. Débug : navire fini à quai. **Flotte** : équipage par postes,
  ordres (aller, attaquer, accoster, ancre), combat au canon, cargaison, commerce dans les ports.
- **Barques à rames** (4 lutins) : chaque navire en emporte selon sa taille (1 à 4) ; descendre à terre et remonter
  à bord, se déplacer, pêcher ; on peut aussi en construire au chantier naval.
- **Pêche** : bancs de **saumons**, **morues** et **harengs** (depuis la rive ou en barque) ; nouveaux plats :
  saumon grillé, tourte au saumon, morue salée, ragoût de morue, harengs fumés, soupe de poisson.
- **Pirates** en mer : ils arrivent du large, chassent vos navires et bombardent la côte ; butin d'or.
- **Ports** marchands sur les côtes (vendre, acheter) ; votre capitainerie attire des navires marchands.
- **Types de carte** : vallée, **archipel**, **deux grands continents**, **grand fleuve large**.
- **Animaux** : buffles sauvages, dindes.
- **Finitions** : bureau de chancellerie, tapisserie aux armes et zone de réserve avaient encore un cube gris :
  vrais modèles. Sons : canon, vagues.
- Anciennes sauvegardes compatibles.

## 1.4.3 — Fenêtres, douves, interface allégée (2026-11-28)
- **Fenêtres** : choisir « Vitrail », « Vitre » ou « Ouverture » les rend posables tout de suite (cadre en planches
  ou dernier cadre choisi) ; nouveau raccourci ◫ sous la bulle (ouverte → vitrée → vitrail) ; la forme suivante ◩
  passe aussi par les fenêtres ; en construction libre (débug) les fenêtres se posent dans le mur.
- **Pont-levis sur une douve** : baissé, son tablier couvre l'eau (et la case sous la charnière) : les lutins
  sortent et entrent. Levé, l'eau revient. Herse levée : passage libre.
- **Ordres** : un « Aller ici » lointain se fait par étapes (plus de « pas de chemin » au bout de la carte) ;
  un nouvel ordre part tout de suite ; « Explorer » donné la nuit part sans camper d'abord.
- **Pièces** : plus d'objets que le minimum ne change rien (3 lits + 2 coffres = chambre) ; remplir les critères
  d'une pièce plus haute la transforme (+ un râtelier = garnison ; 4 lits = dortoir).
- **Barre du haut** : vitesse en menu déroulant (affiche Pause / x1 / x2 / x4) ; ressources en dessins (épi de blé,
  bûche, pierre, minerai, pièces d'or) ; bouton « i » retiré (Retour gardé).
- **Gestion › Ressources** : chaque ressource avec son dessin et son nom, catégorie en menu déroulant.
- **Ordres d'un lutin** : barre sur deux lignes, à droite de la fiche, la croix ne dépasse plus l'écran.
- **Paramètres › Graphismes › Résolution** : du petit téléphone à la grande tablette, au plus l'écran de l'appareil.
- **Débug › Lutins coincés** : débloquer les coincés, téléporter le lutin choisi, tous à la charrette.
- Anciennes sauvegardes compatibles.

## 1.4.2 — Gravité, sous-sols et menu Pièces (2026-11-28)
- **Gravité** : un lutin tombe quand on creuse ou enlève le sol sous ses pieds (jusqu'au premier sol, ou dans
  l'eau) ; s'il est emmuré par un bloc posé, il remonte dessus. Il n'est plus bloqué.
- **Sous-sols et étages** : avec le curseur d'étage, on sélectionne les lutins, objets, portes, animaux et plantes
  sous la coupe ; tout ce qui est au-dessus est caché (plus de clic qui bute sur le sol du dessus). Les ordres,
  zones, récolte, terrain et choix d'endroit visent aussi sous la coupe.
- **Construire › Pièces** : un bouton par pièce (salle du trône, chambre, cuisine, chapelle…) ; il déroule ce qu'il
  faut pour qu'elle soit reconnue et les meubles qui conviennent, plus les portes. Le menu Meubles reste complet.
- **Cloche de mobilisation** plus grave et plus douce (~7 dB de moins).
- Anciennes sauvegardes compatibles.

## 1.4.1 — Campagne, cinématiques dessinées, villages IA vivants (2026-11-27)
- **Cinématique d'ouverture dessinée** (Remotion) : le logo d'Ashura se dessine au pinceau puis le papier noir
  brûle (bords incandescents, braises) ; les lutins arrivent dans la vallée, les clans s'unissent et bâtissent,
  la guerre contre les orcs, la diplomatie, la vallée prospère et le titre. Musique : Heroic Age. Toucher deux fois
  pour passer.
- **Mode Campagne** (Jouer › Campagne) : 7 chapitres de l'arrivée à l'Empire, **Maître Ombelin** le conseiller
  (portrait dessiné, récit, missions, astuces), récompenses, **mini-cinématique dessinée** à chaque chapitre,
  musiques de paix, de guerre et de victoire.
- **Villages IA** : métiers (fermiers, bûcherons, mineurs, artisans, bâtisseurs, soldats), production, repas,
  famine, ventes ; bâtiments payés en or et en matériaux ; **améliorations** (niveaux 1 à 3) ; forge, marché,
  grande halle ; villageois habillés selon leur métier ; détail visible dans la diplomatie.
- **Musiques** (Kevin MacLeod, CC BY 4.0) : Master of the Feast, Five Armies, Clash Defiant, Achilles, Heroic Age.

## 1.4.0 — Armées, diplomatie, villes, Campagne Impériale (2026-11-27)
- **Unités** : type (mixte, cavalerie, fusiliers, lanciers, épéistes, catapulte), arme et cheval pour l'unité ou
  pour chaque soldat, catapulte servie (elle vise, se charge, tire et suit l'unité), cuisinier et lieutenants ;
  **sous-unités** commandées à part (une de base, +1 tous les 5 niveaux de Commandement) ; unités jusqu'à 40 soldats ;
  panneau **⚙ Gérer l'unité**.
- **Commandant** : bicorne à plume, +20 % de PV. **Entraînement** force (dégâts), agilité (vitesse de marche et
  d'attaque), robustesse (PV). Compétence **Commandement** (monte en combattant, renforce les soldats).
- **Armes en main** : fusil à l'épaule en marche, en joue à l'arrêt ; lance haute puis en pique (transition douce).
- **Repos ☾** : camp de tentes et repas du cuisinier ; **✦** entraînement ; barre d'ordres par sous-unité (T/C/1/2).
- **Diplomatie** à 7 niveaux (ennemi mortel → alliance), cadeaux d'or ou de vivres, banquet, commerce, pacte,
  tribut, alliance, intrigues ; **diplomate** (formé à la Chancellerie) dont le **charisme** et la compétence
  Diplomatie renforcent les effets et débloquent des actions. Les voisins amicaux font des cadeaux.
- **École** : cours d'éloquence (charisme) et **cours du soir** pour adultes. **Statistiques** (royaume et lutins).
- **Villages et villes** : balise de royaume / balise de village ; panneau des villages (foyers, maisons, ateliers et
  artisans, commandes, soldats, unités, bâtiments) ; une ville = 50 habitants + château, geôle de 5 cages, une maison
  par foyer, caserne, camp d'entraînement. **Compteur ☺** de lutins en haut : liste filtrée (village, métier,
  soldats, âge).
- **Bandits** gris des grandes forêts : attaques, pillages (chez nous et chez les voisins), camps à vider (butin).
  **Combats entre PNJ** (bandits, orcs, voisins).
- **Mode Bataille** : carte plaine, forêt ou collines ; poser alliés (fusiliers, lanciers, épéistes, cavaliers) et
  ennemis (orcs, bandits, soldats voisins) ; former et gérer les unités.
- **Campagne Impériale** : carte 40 × la moyenne, générée par zones autour de la caméra (bas, moyen, haut) ou
  entièrement (Ultra, personnalisé) ; 8 factions (5 nouvelles) qui **bâtissent** selon leurs schémas (champ, atelier,
  grenier, chapelle, caserne, tour, château), avec leurs règles de production et un peu de diplomatie.
- **Graphismes Ultra**. **Menus par catégories** (Construire, Terre, Peuple, Armée, Royaume, Gestion). Guide complété.

## 1.3.2 — Ferme, ateliers réels, terrain, unités (2026-11-27)
- **Arbres, buissons, plantes** : on les touche pour voir ce qu'ils donnent et Couper / Cueillir / **Enlever** ;
  Récolter › Enlever en cercle ; débug « Enlever instantané ».
- **Vrais modèles low poly texturés** (pierre, brique, planche…) pour tous les ateliers qui étaient des cubes : forge
  (foyer, hotte, soufflet, enclume), enclume, verrerie (gros four à verre), four à pain, four de potier, cheminée de
  cuisine avec marmite, puits, meule, brasserie, pressoir, métier à tisser, rouet, herboristerie, tannerie, tailleur,
  ébéniste, cuve de teinture, école, bibliothèque, atelier de maître, établi.
- **Raccourcis sous la bulle** de construction : outils, forme, sens ⟳, annuler, déplacer ; ⟳ tourne les objets
  (fantôme du vrai modèle). Un gros objet se touche **n'importe où sur son volume** (fiche, gomme).
- **Unités** : uniforme aux couleurs de l'étendard, une case par soldat (plus de chevauchement), rangs alignés,
  formation **double ligne** ; **barre d'ordres** verticale à symboles (⬇ aller, ⚔ attaquer, ✋, ⌂, ◎, formations) :
  chaque toucher donne un ordre. **Marqueur** là où l'on touche la carte. **Catapulte** : PV, dégâts, portée.
- **Eau** : elle remplit les trous creusés à côté. **Menu Terrain** : eau (seau d'eau), terre, herbe, pierre, sable,
  arbres, buissons, enlever ; coût en ressources ; débug gratuit et instantané. Nouveaux objets : seau, seau d'eau.
- **Élevage** : vaches (lait, viande, peaux) et cochons (viande, peau), achetés / vendus au marchand, abattus d'un
  toucher, petits quand ils sont bien nourris ; **clôtures** fines qui se relient, portillon ; râtelier à foin, auge.
  Laiterie (fromage, beurre), billot (saucisses, jambon). Cultures : carotte, oignon, navet, citrouille, chanvre ;
  nouveaux plats (pot-au-feu, soupes, tarte au fromage…).
- **Fiche de fabrication** d'un atelier touché : artisans, recette, quantité, « faire / garder / en continu »,
  **file d'attente** ▲ ▼ ✕.
- **Tentes** en peau ou en tissu, 1 place ou couple, + 1 enfant ; les couples s'y ont un enfant ; maisons sans limite
  tant qu'il reste un lit ; **loger une famille** (Lutins › Familles › 🏠).
- **Râteliers d'armes** : fusils, lances ou toutes les armes. **Tas** dans les zones de stockage (50 par case) avec
  la vraie forme des objets.
- Menu du bas : nouveau bouton **Terrain** ; Guide complété.

## 1.3.1 — Pièces, fenêtres, catapultes (2026-11-27)
- **Portes** : on les touche pour ouvrir, fermer, verrouiller 🔒 ou démonter ; non verrouillées, les lutins passent
  (elles s'ouvrent devant eux) ; verrouillées, personne ne passe. La **Gomme** démonte portes, grandes portes, herses,
  ponts-levis et objets touchés ; choisir la Gomme réduit le menu en bulle.
- **Bâtiments = pièces** (seule la tour de guet reste un bâtiment entier) : chapelle (2 bancs d'église, pupitre,
  autel), église (6 bancs, pupitre, autel, 1 vitrail), cathédrale (12 bancs, pupitre, autel, cloche, 4 vitraux) ;
  caserne = garnison (lits, coffre, râtelier) + réfectoire (foyer, table, bancs). Nouveaux objets : banc d'église,
  pupitre, petit autel. École, bibliothèque et atelier de maître deviennent des objets à poser dans une pièce.
- **Cimetière** : zone à désigner (Zones › Cimetière) ; les morts y sont enterrés sous une pierre tombale à leur nom.
- **Créneaux** en demi-bloc. **Fenêtres** (Construire › Fenêtres) : ouverture, vitre ou vitrail, cadre en planches,
  bois, pierre, pierre taillée ou brique, de la taille voulue (Ligne / Remplir sur un mur).
- **Chevaux** redessinés (robes variées, crinière, sabots, selle) ; lanciers et soldats **à cheval** : plus de dégâts
  et d'allonge.
- **Catapulte** : charger (2 pierres), tirer sur un point dans son angle (le rocher casse les constructions et blesse
  les ennemis), tourner, déplacer (2 lutins la poussent et l'orientent).
- **Charrette** orientée dans le sens de la marche, et posée dans cette direction.
- **Guide** complet (accueil et ⚙) : pièces et règles, bâtiments, fenêtres, portes, défense, religion, conseils.
- Crédits : **by Ashura**.

## 1.3.0 — Bâtir, meubler, chevaucher (2026-11-27)
- **Formes de blocs** (Construire › Forme + Sens) : demi-bloc sol et plafond, escalier, pente de toit, coins de toit
  extérieur et intérieur, angle arrondi, quart de cône et quart de dôme (tours rondes, toits pointus, coupoles).
- **Cheminée** (foyer) et **conduit de cheminée** qui fume ; **remparts** avec ou sans meurtrière, empilables ;
  **pont** : tablier et piliers.
- **Herse** 2 × 3 et **pont-levis** 1 à 4 × 1 à 4 : on les touche pour ouvrir / fermer, avec un cadenas ; ils s'animent.
- **Meubles et déco** : lit double, chevet, bibliothèque, tabouret, fauteuil, buffet, candélabre, statue, porte en fer,
  grande porte, tapis (rouge, bleu, vert, fourrure), tapisseries (rouge, bleue, dorée, chasse, aux armes).
- **Lumières** : torche murale, torche sur pied, braseros en pierre et en fer.
- **Loisirs** : tables de dés, d'échecs, de cartes et comptoir de bar ; **bière** (houblon, brasserie) et **vin**
  (vigne, pressoir) ; les lutins viennent s'y détendre (moral).
- **Animaux** : on les touche pour voir leur fiche (PV, infos) et les chasser. **Chevaux** : capture (avec mangeoire
  et abreuvoir), « Cheval » dans la barre d'ordres pour monter (bien plus rapide) ; sol en paille pour les box.
- **Champs** : aperçu des cases puis « Valider ». **Lits** libres pour tous par défaut, ou attribués ; **chambres**
  (lit + coffre) attribuables à un ou plusieurs lutins.
- **Voisins** : ils démarrent comme vous (2 à 10 lutins, réglable) et leur village grandit maison par maison.
- **Menus** : « Jouer » → Continuer, Nouvelle partie, Charger, Tutoriel ; **5 emplacements** de partie (supprimer) ;
  nouvelle partie simple + « Paramètres avancés » ; raids d'orcs 20 → 50 → 100 → 200 jours en boucle.
- **Tutoriel à missions** : bois, tentes, feu, réserve, maison, champs, loups, exploration ; puis on continue la partie.
- Boutons **ℹ Info** et **↩ Retour** en bas à droite (et le bouton retour du téléphone) ; « Creuser instantané » au débug.

## 1.2.1 — Silence dans les menus (2026-11-27)
- Plus aucun bruit de clic quand on touche les boutons des menus et leurs actions (demande d'Ashura).
  La musique, les animaux, les bruits du monde et les sons d'événements restent.

## 1.2.0 — Aventure Royale et royaume (2026-11-27)
Phase 2 et Phase 3, demandées par Ashura.
- **Nouvelle partie** : Bac à sable ou **Aventure Royale** ; carte petite, moyenne (×2), grande (×5), gigantesque (×15) ;
  difficulté (facile à légendaire) ; 0 à 3 villages voisins ; orcs ; raids tous les 50 à 200 jours.
- **Orcs** : camps dans les forêts, raids réguliers annoncés par les tambours, ils cassent les murs, les blocs sans appui
  s'effondrent ; on peut attaquer et détruire leurs camps (butin).
- **Défense** : créneaux et remparts, tir depuis les hauteurs, soldats de garnison équipés qui tirent depuis leur poste,
  armures, caserne, tour de guet.
- **Voisins** : villages de lutins jaunes, rouges et vert clair gérés par l'IA (commerce, alliance, guerre, paix, raids,
  conquête de leur village), victoire de l'Aventure Royale.
- **Territoires**, bornes de revendication, **brouillard de guerre**, rencontre des factions, **éclaireurs** (exploration
  autonome, camp la nuit, retour à la base, unité d'éclaireurs).
- **Carte** et minicarte : filtres (territoires, villages, camps, ressources, marqueurs, lutins), marqueurs personnels.
- **Religion** : chapelle, église, autel, cloche ; prêtres, offices, **mariages** et naissances des couples mariés ;
  cardinaux et chef de culte ; religion personnalisée (dogmes) ; prédication chez les voisins et recrutement des convertis.
- **Nourritures** : tarte aux baies, soupe de légumes et aux champignons, pain d'orge, poisson fumé, rôti, galette, compote.
- **Technologies** : fortifications, exercices militaires, théologie, cartographie.
- **Paramètres** en onglets (Son, Musique, Graphismes, Jeu) avec croix ; graphismes détaillés (ombres, distance de vue,
  résolution, anticrénelage, brume, images/s, herbes) ; affichage limité à la distance de vue (grandes cartes fluides).
- **zZz** au-dessus des lutins qui dorment ; tutoriel de départ ; menu **débug** caché (5 touchers dans le coin de l'accueil).

## 1.1.0 — Royaume, ordres et confort (2026-11-27)
Retours d'Ashura sur la 1.0.1.
- **Lutins** : toucher un lutin → barre d'ordres qui reste ouverte (Auto : couper, cueillir, chasser, aller ici ;
  Construire ; Creuser ; Charrette) jusqu'à la croix ✕. Menu Lutins : liste (toucher = choisir, double toucher = centrer
  la caméra), Familles (parents, enfants, frères et sœurs, conjoint), Métiers.
- **Royaume** (nouveau menu) : faction et emblème, seigneur (salle du trône), membres (promouvoir, soldat, cage),
  diplomatie (3 voisins), lois et impôts. Nouveaux meubles : trône, cage en bois, cage en fer. Sol d'entraînement.
- **Militaire** : garnison, soldats en uniforme aux couleurs de la faction qui s'entraînent, **unités** en formation
  (ligne, colonne, carré, coin) avec ordres Aller à / Attaquer / Tenir / Rentrer.
- **Réserves** avec filtre (tout, catégories, objets) ; **charrette** déplaçable par un lutin.
- **Ressources** : menu par catégories (toucher une ressource en haut).
- **Menus** : croix ✕ sur toutes les fenêtres, plus aucun menu sur la barre du bas, joystick de caméra,
  boutons caméra et étage sans bruit de clic.
- **Musique** : 7 morceaux médiévaux et apaisants de Kevin MacLeod (CC BY 4.0, voir Crédits) ; playlist dans
  Paramètres (toutes en boucle, aléatoire, un seul morceau, cocher ses morceaux).
- L'application s'appelle maintenant **World of Lutins**.
- **Logo** de l'application, **fond d'accueil** et **écran de chargement** (barre, phrases drôles, bouton Jouer).
- Corrections : l'XP de combat, les liens de famille, la faction, la recherche et le commerce sont maintenant bien
  sauvegardés ; plus de prénoms en double au départ.

## 1.0.1 — Interface plus claire (2026-11-26)
Retours d'Ashura après le premier essai sur téléphone.
- **Caméra** : boutons pivoter ⟲ ⟳, zoom + −, incliner ⤒ ⤓ (en plus des gestes) ; deux doigts déplacent la vue.
- **Étage** : bouton « ▤ » dans la barre du haut → jauge déroulante avec « + » en haut, « − » en bas, numéro de couche affiché, « Tout voir ».
- **Construire** : catégories en haut (Blocs, Sols et routes, Meubles, Décoration, Ateliers, Bâtiments), choix en dessous ;
  choisir un élément réduit le menu en **bulle** sur le côté (toucher la bulle le rouvre) ; « ✋ Déplacer » pour bouger la caméra menu ouvert ;
  « ↶ Annuler » annule le dernier groupe de plans ; la **Gomme** annule un plan ou démonte un objet (matériaux rendus).
- **Récolter** : mode « ✕ Annuler » (annule les ordres dans le cercle), « ↶ Dernier ordre », menu compact ;
  **cercles lumineux** au sol sous chaque arbre, plante, gibier ou poste de pêche ciblé.
- **Zones** : « Réserve » / « Retirer réserve » — zones de stockage au sol (dalles dorées) ; les lutins déposent, prennent
  les matériaux et mangent à la réserve la plus proche.

## 1.0.0 — Bac à sable complet (2026-11-26)
Première version complète du mode **Bac à sable**.

**Monde** : grande carte vierge 256×256×64 en couches (herbe, terre, pierre, roche profonde, socle ; charbon, fer, or, argile, gravier),
grande plaine, rivière, lac, forêts, collines, montagne ; jour/nuit, 4 saisons, hiver enneigé, brume.
**Lutins** (2 à 10 au départ) : besoins (faim, sommeil, chaleur, moral), PV, métiers par outil avec niveaux et XP mémorisés,
naissances, enfance et école, formations (chercheur, maître d'école, artisan expert, guérisseur), vieillesse.
**Construction** au doigt : bloc, ligne, rectangle, mur, gomme, routes (terre ×1,3 ; pavée ×1,6), curseur d'étage, annuler/rétablir ;
les plans sont bâtis par les lutins (matériaux apportés depuis la réserve). Pièces détectées, moral selon la décoration.
**Récolte** : couper, creuser (largeur/longueur/profondeur réglables), puits, cueillir (baies, lin, champignons, plantes médicinales, roseaux),
chasser au fusil à silex, pêcher ; sélection en cercle de 1 à 20 cases ; tâches assignables à des lutins précis.
**Agriculture** : champs case par case (blé, orge, lin, pomme de terre, chou), rendements réalistes, paille.
**Fabrication** : 70 recettes, 20 ateliers (scierie, tailleur, four à briques, verrerie, fourneau, enclume, moulin, four, rouet,
métier à tisser, couture, teinture, tannerie, ébéniste, herboristerie…) : planches, poutres, verre, fioles, lingots, outils, armes,
meubles (lit, table, chaise, banc, coffre, armoire, étagère, porte, tonneau, caisse, râtelier), décorations (lanterne, tapis, pot de fleurs, fanions).
**Faction** : éditeur (nom, devise, couleurs, écu, partition, symbole) ; fanions muraux et sur poteau ; uniforme aux couleurs.
**Défense** : loups (la nuit) et ours, cloche (Mobiliser avec fusil ou lance / Se cacher), XP de combat, guérisseur et potions.
**Gestion** : affectation lutin → bâtiment, commandes d'atelier, tableau de bord, rangs (Campement → Bourg), objectifs, alertes,
marchand ambulant (acheter / vendre contre de l'or), recherche et technologies.
**Son** : 3 musiques originales, ambiances selon la caméra et le zoom (forêt, eau, nuit, vent, feu), bruitages.
**Sauvegarde** automatique (5 min, mise en arrière-plan) ; menus principal, engrenage, paramètres (volumes, qualité), crédits.
