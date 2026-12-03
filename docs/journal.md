# Journal du marathon (Bac à sable J0 → J8)

Reprise : lire ce fichier, puis `prompts/03-reprise-et-corrections.md`.

| Jalon | État | Preuves |
|---|---|---|
| J0 — Fondations | **fait** | 10 tests verts ; build GitHub Actions vert (tests + APK) ; `docs/captures/titre.jpg` |
| J1 — Le monde en blocs | **fait** (perf téléphone non mesurée) | même graine = même monde (test) ; 256×256 : génération 2,4 s, maillage 2,4 s, pire chunk 5,2 ms, 376 k triangles (CPU cloud) ; `monde_128.jpg` |
| J2 — Construire au doigt | **fait** | rayon DDA + face, ligne/remplir/mur/gomme, annuler/rétablir, curseur d'étage ; test « tour creuse de 10 + escalier » ; `construire.jpg` |
| J3 — Les Lutins | **fait** | A* (marche d'1 bloc max), tour + escalier atteinte (test), 3 jours simulés sans blocage (test), métiers connus (test), sauvegarde colonie ; `lutins.jpg`, `fiche.jpg` |
| J4 — Récolte & métiers | **fait** (panneau bâtiments au J6) | bois et pierre arrivent en réserve sans action (tests couper/creuser/cueillir/chasser/assigner) ; `recolte.jpg`, `travail.jpg` |
| J5 — Les lutins bâtissent | **fait** | maison (murs, toit, porte, 4 lits) bâtie par les lutins, reconnue « maison », ils y dorment (test) ; tentes attribuées ; `village.jpg` |
| J6 — Agriculture & production | **fait** | champ case par case → récolte + paille (test), blé → farine → pain avec l'eau du puits (test), hiver de 5 jours en autonomie (test) ; `ferme.jpg` |
| J7 — Prédateurs, gestion & sauvegarde | **fait** | loups (nuit) et ours, milice qui abat le loup (tests), sauvegarde → réouverture identique (test), rangs/objectifs/bilan (tests) ; `loups.jpg` |
| J8 — Familles, école & recherche | **fait** | enfant né au village → école → chercheur → « Écriture » découverte (test) ; mort de vieillesse (test) ; `recherche.jpg` |

## J0 — Fondations
Plan : projet Godot 4.7.2 (rendu Mobile, paysage 20:9), autoloads (EventBus, DataRegistry, Rng, GameClock, SaveManager,
Settings, GameSetup), GUT 9.7.1 headless, export Android arm64 (`com.ashura.worldoflutin`), workflow GitHub Actions
(tests puis APK, publication `dernier-build` sur main), écran titre au style validé avec configuration de partie (2-10 lutins, graine).

## Choix faits sans Ashura
- Godot **4.7.2** (dernière 4.7.x stable avec image godot-ci identique).
- Nom de paquet Android : `com.ashura.worldoflutin`.
- GUT récupéré via le CDN jsDelivr (les archives GitHub d'autres dépôts sont bloquées dans l'environnement cloud).
- Chariot de départ : 6 peaux (2 tentes), le reste par la chasse.
- Carte par défaut 256×256×64 ; si la perf ne tient pas sur le Xiaomi, 128×128 par défaut (mesure au J1).

## Problèmes connus
- Le travail est poussé sur la branche de session `ccr-a284deb7-1npond` ; la fusion dans `main` (qui publie l'APK) attend l'accord d'Ashura.

## J1 — Le monde en blocs
- Chunks 16³ (1 octet/bloc), `VoxelWorld` (vérité), `WorldGenerator` (FastNoiseLite seedé : plaine, rivière, lac, collines, montagne, couches, poches de minerais),
  `ChunkMesher` (faces visibles, tampon 18³, thread `WorkerThreadPool`), arbres/buissons en `MultiMeshInstance3D`, `CameraController` tactile, `SkyLight`.
- Outils : `tools/capture/capture.gd` (captures réelles sous Xvfb), `tools/bench/bench_world.tscn` (mesures).
- Non testé : 60 img/s sur le Xiaomi (la capture cloud tourne en rendu logiciel, ~8 img/s, non représentatif).

## J2 — Construire au doigt
- `VoxelRaycast` (DDA), `Shapes` (ligne, rectangle, mur, boîte de creusage), `EditHistory` (annuler/rétablir), `BuildTool` (1 doigt = construire,
  2 doigts = caméra, aperçu bleu / rouge pour la gomme), `BuildPanel`, curseur d'étage.
- Mode créatif : pose instantanée. Au J5, `BuildTool.place_handler` transformera les poses en plans pour les bâtisseurs.

## J3 — Les Lutins
- `Pathfinder` (A* + tas binaire, routes moins chères), `Lutin` (besoins, métiers connus niveau + XP, chemin), `Colony` (apparition autour du chariot
  avec le contenu de `start.json`, besoins, manger à la réserve, dormir la nuit, flâner ; budget de chemins par tick), `Stockpile`.
- Vue : `LutinModel` (modèle validé reconstruit en primitives, tenues de `data/outfits.json`), `LutinsView` (lissage, animation, sélection au doigt),
  `LutinSheet` (fiche), chariot de départ.

## J4 — Récolte & métiers
- `Flora`, `Fauna` (cerfs, sangliers), `GroundItems`, `TaskBoard` + `TaskExec` : couper, creuser (boîte + / −), puits, cueillir (cercle 1-20),
  chasser (fusil : portée, recharge, dégâts de `equipment.json`), pêcher (tâche répétée), transport automatique par les porteurs (et lutins libres).
- Métiers = outils de la réserve (`Colony.change_job`), mode auto au départ, métiers connus avec XP et vitesse par niveau.
- Interface : menu Récolter (aperçu cercle/boîte, Valider, Assigner…), panneau Lutins (métier, Auto), ressources en haut (Nourriture déroulante),
  routes terre/pavée dans Construire, outil visible seulement en action.
- Reste à faire plus tard : panneau d'affectation lutin → **bâtiment** (au J6, quand les ateliers existent).

## J5 — Les lutins bâtissent
- Écran de configuration (titre → Nouvelle partie) : 2 à 10 lutins, graine.
- `Structures` (tente, feu de camp, établi, lit, foyer, table, étagère, porte, torche), `RoomDetector` (air fermé, porte = fermeture, type selon `rooms.json`).
- `BuildExec` : plan → le bâtisseur prend les matériaux à la réserve → pose ; règle de solidité ; portée de 3 blocs en hauteur (`build_reach_up`).
- En partie, l'outil Construire crée des **plans** (bleus) ; la gomme annule un plan ou ordonne une démolition (rouge). Lits/tentes attribués automatiquement.
- Problème connu : un plan peut être posé à travers un arbre (le tronc reste visible).

## J6 — Agriculture & production
- `Fields` (cases planifiées → labourées → semées en saison → mûres → récoltées ; rendements × fertilité × niveau ; rien ne pousse l'hiver),
  `Production` (commandes « garder N » / « faire N » par atelier, une à la fois ; postes de travail et mode auto ; bois de chauffage l'hiver).
- Tâches « labourer, semer, récolter, fabriquer » : le lutin va chercher les intrants à la réserve (`BuildExec`).
- Menus : Zones (champs par case ou rectangle, culture par case), Gestion (ateliers, affectation lutin → bâtiment, commandes).
- Froid : l'hiver, la chaleur baisse loin d'un feu (rayon `heated_radius`) ; feu sans bûches = alerte.

## J7 — Prédateurs, gestion & sauvegarde
- `Combat` : loups (chassent la nuit, en meute), ours ; PV/dégâts/portée/cadence fixes (`animals.json`, `equipment.json`) ; les lutins ont des PV et se défendent ;
  cloche Mobiliser (arme prise en réserve : fusil, sinon lance ; uniforme bleu affiché) / Se cacher / Fin ; XP de combat et tableau de chasse ; potions ; mort.
- `Village` : rangs (`ranks.json`), objectifs (`objectives.json`), bilan quotidien, alertes (famine, froid, bois). `GameSim` regroupe toute la simulation.
- Sauvegarde : auto toutes les 5 min (`autosave_s`), à la mise en arrière-plan et à la fermeture ; test d'aller-retour complet strictement identique.
- Interface : Militaire (cloche, armes, combattants), Tableau de bord (dans Gestion), alertes en bulles, rang dans la barre du haut.
- Non fait : le guérisseur ne va pas encore soigner activement (les blessés boivent une potion à la réserve) ; formation du guérisseur au J8.

## J8 — Familles, école & recherche
- `Population` : vieillissement quotidien, naissances (couple dans une maison fermée avec un lit libre, ≥ 5 jours de nourriture, moral ≥ 50), mort de vieillesse.
- `Education` : école (maître affecté, cours au choix ou équilibré), formations (bibliothèque → chercheur, atelier de maître → artisan expert,
  herboristerie → guérisseur ; formation courte d'adulte à 50 % d'efficacité), production de recherche.
- `Research` : points, choix, effets (rendement, école, farine, vitesse de recherche) et déblocages (blocs et bâtiments grisés tant que non découverts).
- Les enfants ne travaillent pas : école le jour, jeux près de la maison ; les métiers spécialisés exigent une formation.
- Interface : Gestion → Recherche (technologies, cours de l'école, inscriptions).

## v1.6.1 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.6.1.
- Preuves : `tests/test_v161.gd` (dort dans son lit la nuit, affectation et prérequis, sauvegarde, pièce vide
  dans la liste) ; 251 tests verts ; gdlint propre ; contrôle des menus : 0 chevauchement ; capture de l'onglet Pièces.
- Choix faits sans Ashura : une pièce affectée mais incomplète ne compte pour aucun rôle (« en préparation ») ;
  le lutin rejoint son lit à pied et s'y couche une fois à côté.
- Non testé : sur téléphone.

## v1.6.0 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.6.0.
- Preuves : `tests/test_v160.gd` (échelles mur et puits, échafaudage, revêtement + sauvegarde, détail des pièces,
  menu des métiers, aucun bloc gris) ; 248 tests verts ; gdlint propre ; contrôle automatique des menus
  (`v16_overlap` : 0 chevauchement) ; captures des menus, des textures, du mur décoré, du toit.
- Choix faits sans Ashura :
  - textures générées en code (tools/style/atlas_hd.py, 64 px) ; tableaux peints par tools/style/paintings.py ;
  - revêtement : coût = moitié du bloc, posé tout de suite (pas de bâtisseur) ; il ne change que la face du dessus ;
  - échafaudage : bloc traversable ; on le démonte avec la gomme (rend sa planche) ;
  - sélection de groupe : les lutins vont en carré autour de l'endroit touché ;
  - fenêtres compagnes (restent ouvertes par-dessus) : filtre de réserve, menu Unité (depuis Militaire).
- Non testé : sur téléphone.

## v1.5.1 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.5.1.
- Preuves : `tests/test_v151.gd` (modèles, règles de la zone, bâtiments dans la zone, pièce Capitainerie, sauvegarde) ;
  241 tests verts ; gdlint propre ; plus aucun objet constructible en bloc gris (vérifié sur toute la liste) ;
  captures de chaque modèle (galerie : `galerie:solo:<id>`).
- Choix faits sans Ashura :
  - la zone ne demande pas de minimum de terre ; seuls 20 % d'eau et 50 × 50 à terre sont imposés ;
  - grue de quai : emprise 1 × 1 sur 3 de haut (avant : 1 × 3 sur 1 de haut) ;
  - les pontons restent posables partout (ce sont des blocs) ;
  - la capitainerie en bâtiment entier n'est plus proposée (gardée pour les ports marchands et les vieilles parties).
- Non testé : sur téléphone.

## v1.0.0 (après J8, demandes d'Ashura)
- Fabrication : 70 recettes, nouveaux ateliers (verrerie, ébéniste, couture, teinture), métiers verrier et ébéniste ; test de cohérence :
  chaque ingrédient s'obtient, chaque atelier/métier existe, chaque outil se fabrique.
- Nature : champignons, roseaux (berges), choux, minerai d'or ; buissons avec baies visibles / cueillis.
- Son : `tools/audio/generate_audio.py` (synthèse originale) → 3 musiques, 5 ambiances, 13 bruitages ; `Audio` (autoload) + `SoundDirector`.
- Faction : éditeur (titre → Nouvelle partie, et Gestion → Faction), emblème dessiné (`Emblem`), fanions 3D, uniforme aux couleurs.
- Meubles et décorations en 3D, moral selon la décoration ; poser un plan sur un arbre ordonne de le couper.
- Commerce (marchand + dialogue), guérisseur actif, Paramètres (volumes, qualité), Crédits, version 1.0.0.
- Performance : recherches de chemin étalées sur plusieurs ticks ; tick moyen 3,5 ms (50 lutins, grande carte, CPU du cloud).

## v1.0.1 (retours d'Ashura sur téléphone)
- Fait : boutons caméra, jauge d'étage déroulante (+ / − / numéro de couche), menu Construire par catégories avec bulle,
  annulation des plans / ordres de récolte / démontage, cercles lumineux sur les cibles, zones de réserve.
- Preuves : 92 tests GUT verts (nouveau `tests/test_orders.gd`), gdlint propre, captures `build/captures/v101_*.png`.
- Choix faits sans Ashura : la réserve reste un stock global ; une zone de réserve est un **point de dépôt/retrait**
  supplémentaire (le plus proche est utilisé), pas un inventaire séparé. Démonter un objet rend tout son coût.
- Non testé : sur téléphone (à faire par Ashura).

## v1.1.0 (retours d'Ashura sur la 1.0.1)
- Fait : ordres directs aux lutins, menu Lutins (liste, familles, métiers), menu Royaume (faction, seigneur, membres,
  prison, diplomatie, lois et impôts), garnison, soldats et entraînement, unités en formation, réserves filtrées,
  charrette déplaçable, menu Ressources, croix sur toutes les fenêtres, joystick, playlist de 7 musiques CC BY,
  logo, fond d'accueil, écran de chargement.
- Preuves : 104 tests GUT verts (nouveaux `tests/test_realm.gd`, filtres de réserve, playlist), gdlint propre,
  tick 3,4 ms (50 lutins), captures `build/captures/v11_*.png`.
- Bogue ancien corrigé : XP de combat, parents, faction, recherche et commerce n'étaient pas sauvegardés.
- Choix faits sans Ashura :
  - « Construire » en mode ordres pose le matériau choisi dans le menu Construire ;
  - la guerre et la paix ne changent que le statut (les raids arrivent avec l'Aventure Royale) ; l'accord commercial
    améliore les prix du marchand ;
  - un soldat est un métier sans tâche civile ; 2 places sans garnison, puis 1 par lit de garnison ;
  - le stock reste commun, les réserves décident seulement où déposer et prendre chaque ressource ;
  - nom de l'appli : « World of Lutins » (comme le logo), validé par Ashura ; l'identifiant Android ne change pas
    (com.ashura.worldoflutin) pour garder les sauvegardes et installer par-dessus.
- Non testé : sur téléphone.

## v1.5.0 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.5.0 (fluidité, Monter le camp, épées et armures, canon, chariot, navires avec concepteur,
  équipage et combat, barques à rames, pêche et bancs de poissons, pirates, ports, cartes archipel / continents /
  grand fleuve, buffles et dindes, objets gris finalisés).
- Preuves : 236 tests GUT verts (nouveaux : test_v15_perf, test_v15_camp, test_v15_arms, test_v15_ships,
  test_v15_boats, test_v15_world) ; tous les scripts compilent (tools/check_scripts.gd) ; gdformat et gdlint propres ;
  captures `build/captures/v15_*` (camp, armes, modèles, navires entier / coupe / couches / chantier, mer, concepteur,
  barques, cartes vues du dessus, animaux) ; outils `tools/bench/bench_full` (tick complet, LAYOUT=archipelago),
  `tools/bench/audit_models` (0 objet gris), `tools/bench/map_preview`, `tools/capture/model_sheet`.
- Performance (PC cloud, tick complet) : 30 lutins 6,2 → 1,7 à 2 ms ; 100 lutins 6,8 → 3,8 ms (archipel, 3 pirates en
  mer). Cause principale trouvée : les chemins impossibles (balades vers un endroit inaccessible) prenaient 94 % du
  calcul. Lutins dessinés en 5 morceaux au lieu d'une trentaine.
- Choix faits sans Ashura :
  - nombre de gardes = par équipe (1 à 10), le commandant et les rôles ne montent pas la garde ;
  - le camp emporte 2 repas par soldat pris à la réserve ; ce qui reste revient à la réserve quand on lève le camp ;
  - le canon tire 1 boulet + 1 poudre noire, de 6 à 80 blocs ;
  - les navires sont des objets qui se déplacent sur l'eau (pas des blocs), dessinés à partir de leur plan ;
  - « Valider » au concepteur donne un navire fini à quai quand le débug « Navires instantanés » (ou Construction
    libre) est activé ;
  - barques : 1 + 1 tous les 10 blocs de longueur ; une barque se construit tout de suite au chantier (petite) ;
  - les pirates n'apparaissent que sur une carte avec de la mer libre, à partir du jour 6.
- Relecture indépendante (agent) : 11 remarques, corrigées — navires bloqués par une recherche de route sans fin
  (budget partagé, pause après un échec), marchand bloqué qui empêchait les suivants, routes perdues au chargement,
  « Tous débarquent » sans effet, lutin coincé sur un ancien navire, cuisinier et soldats qui tremblaient au camp,
  soldat resté planté au camp après avoir quitté l'unité, quais PNJ ignorés par la navigation, navire bloqué si le
  chantier est démoli (matériaux rendus), valeurs passées dans data/naval.json, fichiers trop longs découpés.
  Reste connu : les capitaineries des ports PNJ sont des objets démolissables par le joueur.
- Non testé : sur téléphone (fluidité réelle, tactile du concepteur).

## v1.4.3 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.4.3.
- Preuves : `tests/test_v143.gd` (vitrail, pièces, pont-levis sur l'eau, herse, ordre au bout de la carte,
  exploration de nuit, débloquer, résolutions, icônes) ; 205 tests verts ; gdlint propre ; captures (barre du
  haut, menu vitesse, ordres du lutin, Ressources, raccourci fenêtre).
- Choix faits sans Ashura :
  - dortoir (4 lits) passe avant chambre et maison : à 4 lits, c'est un dortoir ; plus de « au plus N lits » ;
  - la résolution règle la finesse du rendu 3D (l'interface reste nette) ; la liste vient de data/graphics.json ;
  - les dessins des ressources sont faits en code (aucune image), d'après la forme de leurs tas ;
  - les catégories du menu Construire restent en boutons (plus rapide au doigt), Ressources passe en déroulant.
- Non testé : sur téléphone.

## v1.4.2 (demandes d'Ashura)
- Fait : gravité des lutins (chute quand on creuse sous eux, remontée s'ils sont emmurés) ; sélection des lutins,
  objets, portes, animaux et plantes sous le curseur d'étage (sous-sols, étages), ce qui est au-dessus est caché ;
  Construire › Pièces (une liste déroulante par pièce avec les meubles nécessaires) ; cloche de mobilisation
  plus grave et ~7 dB moins forte. Anciennes sauvegardes compatibles (aucun champ nouveau à sauvegarder).
- Preuves : `tests/test_v142.gd` (chute, durée de chute, emmuré, rayon et objets sous la coupe, menu Pièces),
  tous les tests GUT verts, gdlint propre ; captures du menu Pièces et du curseur d'étage.
- Choix faits sans Ashura :
  - pas de dégâts de chute (non demandé) ; vitesse de chute 8 blocs/s ;
  - à l'atterrissage, la tâche en cours est relâchée et reprise plus tard ;
  - les tentes et le feu de camp ne sont pas proposés dans les pièces (dehors).
- Non testé : sur téléphone.

## v1.4.1 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.4.1.
- Preuves : tests GUT verts (nouveau `tests/test_v141.gd` : économie IA, améliorations, campagne, sauvegarde),
  gdlint propre, tous les scripts compilent ; cinématiques rendues par Remotion (`cinematics/`, `node render.mjs all`
  puis `tools/cinematics_export.sh`) ; capture de la cinématique jouée dans Godot (`build/captures/v141_intro.png`).
- Choix faits sans Ashura :
  - cinématiques en Ogg Theora 1280 × 576 (le seul format vidéo de Godot) : intro ~19 Mo, chapitres ~2 Mo chacun ;
  - le logo est une image : il « se dessine » par traits de pinceau qui le révèlent (anneau, visage, nom) ;
  - conseiller : « Maître Ombelin » ; 7 chapitres, missions et récompenses dans data/campaign.json ;
  - la cinématique d'ouverture passe à chaque lancement de l'appli (pas en revenant au menu) ;
  - musiques choisies : Heroic Age (ouverture), Master of the Feast (paix), Five Armies / Clash Defiant (guerre),
    Achilles (victoire) — Kevin MacLeod, CC BY 4.0, crédités.
- Non testé : sur téléphone (lecture vidéo Theora sur Android).

## v1.4.0 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.4.0.
- Preuves : 180 tests GUT verts (nouveaux `test_v14_units`, `test_v14_realm`, `test_v14_bandits`, `test_v14_battle`,
  `test_v14_imperial`), gdlint propre, tous les scripts compilent, captures `build/captures/v14_*`.
  Tick moyen 1,9 ms (Aventure Royale, PC). Campagne Impériale : une zone 64 × 64 se génère en ~180 ms (PC, fil de
  travail), chargement de départ ~25 s sur PC (plus long sur téléphone).
- Choix faits sans Ashura :
  - Campagne Impériale : 2 336 × 2 336 blocs ; zones de 64 × 64 ; zones lointaines jamais modifiées oubliées puis
    régénérées à l'identique ; seules les zones modifiées sont sauvegardées (décision d'Ashura : zones en bas / moyen /
    haut, tout au départ en Ultra / personnalisé) ;
  - entraînement : 10 niveaux par qualité (+6 % dégâts, +4 % marche / +5 % attaque, +8 % PV par niveau) ;
    Commandement : +2 % aux soldats par niveau, 20 niveaux, une sous-unité de plus tous les 5 niveaux ;
  - diplomatie : seuils -75 / -40 / -10 / 15 / 40 ; actions débloquées aux niveaux 0 à 6 de Diplomatie ;
  - ville : 50 habitants, salle du trône, 5 cages, une maison (pièce avec lits) par foyer, garnison + réfectoire,
    4 cases de sol d'entraînement ; rayon d'un village : 40 blocs ;
  - bandits : un camp pour 40 000 cases de carte (12 au plus), pillage tous les 9 jours ;
  - mode Bataille : construction libre et réserve d'armes ; les ennemis posés foncent sur nos soldats.
- Non testé : sur téléphone (dont la Campagne Impériale en Ultra : chargement très long).

## v1.3.2 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.3.2.
- Preuves : 155 tests GUT verts (nouveau `tests/test_v132.gd` : enlever, volume des objets, clôtures, portillon,
  tentes, élevage, file d'atelier, formations sans chevauchement, eau, terraformation, râteliers, tas, sauvegardes),
  gdlint propre, tous les scripts compilent, captures `build/captures/v132_*`.
- Choix faits sans Ashura :
  - « Enlever » un arbre = le couper (bûches) ; un buisson ou une plante = déraciné par un cueilleur ;
  - clôture = bloc invisible solide sur 2 de haut (les bêtes ne sautent pas) ; portillon fermé = personne ne passe ;
  - vache 60 or, cochon 35 or, revente à 70 % ; lait 2 par vache nourrie et par jour ; un petit tous les 12 jours
    (vache) / 8 jours (cochon) s'il y a au moins 2 bêtes nourries (20 au plus par espèce) ;
  - terraformation : coût payé à l'ordre, remboursé si on annule ; eau = 1 seau d'eau (le seau revient) ;
  - l'eau coule dans les trous seulement depuis une case d'eau voisine, 400 cases au plus par vague ;
  - tentes : 1 ou 2 adultes + 1 enfant ; un tas = 50 unités ; les armes vont au râtelier qui les accepte.
- Non testé : sur téléphone.

## v1.3.1 (corrections et demandes d'Ashura)
- Fait : voir CHANGELOG 1.3.1. Preuves : 141 tests GUT verts (nouveau `tests/test_v131.gd`), captures `build/captures/v131_*`.
- Choix faits sans Ashura : école, bibliothèque, atelier de maître et meule deviennent des objets (pas des bâtiments) ;
  fenêtre = forme posée sur un bloc de mur construit (coût : le matériau, +1 verre pour vitre/vitrail) ; catapulte :
  angle de tir ±40°, portée 8 à 45 blocs ; lanciers à cheval ×1,6 (×1,25 en plus à la lance) ; les anciens bâtiments
  entiers (chapelle, église, caserne, cimetière) restent valables dans les vieilles parties mais ne se construisent plus.
- Non testé : sur téléphone.

## v1.3.0 (demandes d'Ashura)
- Fait : voir CHANGELOG 1.3.0.
- Preuves : tests GUT verts (nouveau `tests/test_v13.gd` : formes, herses/ponts-levis, lits, chevaux, loisirs,
  missions, emplacements ; voisins qui grandissent), tous les scripts compilent, captures `build/captures/v13_*`.
- Choix faits sans Ashura :
  - formes = « forme × 4 + sens » stockées à part de la grille (1 octet par bloc conservé) ; on marche dessus comme sur
    un bloc plein ;
  - herse et pont-levis : blocs invisibles solides quand fermés / baissés, modèle 3D animé ; au départ ouverts ;
  - le cadenas empêche seulement de les manœuvrer ;
  - chevaux capturés si mangeoire + abreuvoir ; 1 paille par jour, sinon fuite au bout de 3 jours ;
  - loisirs : bonus de moral qui baisse de 5 par jour ; le bar fait boire une bière ou un vin ;
  - lits sans attribution = libres pour tous ;
  - l'ancienne sauvegarde unique devient l'emplacement 1 ; le tutoriel a son propre emplacement.
- Non testé : sur téléphone.

## v1.2.0 (Phase 2 et Phase 3, demandées par Ashura)
- Fait : voir CHANGELOG 1.2.0 (configuration, orcs, défense, voisins IA, territoires, brouillard, éclaireurs, carte,
  religion et mariages, nourritures, technologies, paramètres, zZz, tutoriel, débug).
- Preuves : 123 tests GUT verts (nouveaux : test_orcs, test_rivals, test_scouting, test_religion), gdlint propre,
  outil `tools/check_scripts.gd` (tous les scripts compilent), captures `build/captures/v111_*`, `v12_*`.
- Performance (PC, partie Aventure Royale avec raid et guerres en cours) : tick moyen 1,9 ms (petite) / 2,3 ms (grande),
  pire tick ≈ 15 ms (bilan quotidien). Génération : grande 10,6 s, gigantesque 31 s sur PC (plus long sur téléphone).
- Choix faits sans Ashura :
  - « 2 / 5 / 15 fois plus grande » = surface (côtés 368, 576, 992) ;
  - Phase 3 = J15 à J20 (voir feuille de route) ;
  - les villages voisins sont représentés par leurs maisons, quelques villageois visibles et une population chiffrée ;
  - seuls les couples mariés ont des enfants ; on ne se marie pas entre proches ;
  - les orcs contournent le terrain naturel et ne cassent que les blocs construits ;
  - la victoire de l'Aventure Royale ne termine pas la partie.
- Non testé : sur téléphone ; génération gigantesque sur téléphone (durée).

## Problèmes connus (v1.0.0)
- **Pas testé sur le téléphone** : ni les 60 img/s, ni le tactile réel, ni le son (le cloud n'a pas de carte son).
- Le tick reste au-dessus de 4 ms au pire (~10 ms) ; sur téléphone il peut être 1,5 à 2 fois plus lent.
- Les lutins attendent parfois une seconde avant de partir (recherche de chemin étalée).
- La relecture du code par un agent indépendant n'a pas été faite (interrompue).
