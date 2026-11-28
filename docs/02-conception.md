# 02 — Document de conception (source de vérité)

> Chiffres = points de départ, ils vivent dans `data/*.json`. **[À VALIDER]** = décision d'Ashura attendue.

# PHASE 1 — MODE BAC À SABLE

## 1. Le monde
- Monde en **blocs de 1 unité**. **Validé : grande carte** pour bâtir librement (châteaux comme petites maisons) :
  **256 × 256 × 64** par défaut, 128 × 128 au choix (`data/world.json`). **[À VALIDER : tenue des 60 FPS à mesurer au J1]**
- **Carte vierge** au départ : aucune construction, juste le chariot des lutins.
- Génération seedée : **grande plaine**, **forêts**, **rivière** (et lac), **collines** riches en minerais, **montagne à explorer**.
- **Couches comme Minecraft** : herbe → terre (2-4) → pierre → roche profonde → socle. Poches de gravier, d'argile (près de l'eau),
  de **charbon** et de **fer** dans la pierre. On creuse **bloc par bloc** : trous, galeries, mines, **puits** (jusqu'à la nappe d'eau).
- **Validé — ordre de creusage simple** : on pose un rectangle, puis des boutons **+ / −** règlent **largeur**, **longueur** et **profondeur**.
  Puits = raccourci 1×1 jusqu'à la nappe.
- Blocs naturels : herbe, terre, terre fertile, sable, gravier, argile, pierre, roche profonde, minerai de fer, charbon, eau (fixe), neige (sommets).
- Tout bloc naturel peut être **creusé** (récolte) sauf l'eau et le socle du fond.
- **Végétation** (objets, pas des blocs) : arbres (plusieurs espèces pour le décor), buissons à baies, roseaux, **lin sauvage**.
- **Un seul bois** : la **bûche**, quel que soit l'arbre. Elle se transforme en **planches** ou en **poutres**, matériaux des blocs.
- **Faune** : **cerfs** et **sangliers** (viande + **peaux**), poissons dans la rivière/lac (pêche). `data/animals.json`.
- **Validé — premiers ennemis dès le Bac à sable : loup** (en meute, la nuit) et **ours** (seul, très solide).
  PV, dégâts, portée et cadence **fixes et réalistes** (loup 40 PV / 8 dégâts / 1,2 bloc ; ours 150 PV / 22 dégâts / 1,6 bloc).
  Les tuer donne de l'**XP de combat** (premiers guerriers). Les **lutins ont des PV et des stats d'attaque** (`population.json` › combat).
  Armes dès la Phase 1 : lance et fusil à silex ; armures et uniformes en Phase 2.
- **Temps** : 1 jour = 6 min à x1 ; 4 saisons × 5 jours. L'hiver : pas de culture, neige, besoin de bois de chauffe.

## 2. Les Lutins
- Petites créatures **bleu sombre** (validé), environ 1 bloc de haut. Départ : **2 à 10 lutins, réglable avant de lancer la partie** (6 par défaut) + un chariot de vivres, de semences et d'outils (`data/start.json`).
- Fiche : nom, **métier**, niveau d'expérience du métier, besoins.
- **Besoins** : faim, sommeil, chaleur (hiver), moral. Moral bas → travail lent ; très bas → il quitte le village.
- **Déplacement** : marche, monte une marche d'**1 bloc**, ne saute pas plus ; escaliers, échelles et ponts à construire pour le reste.
- **Les lutins naissent** (validé) : voir §2b.

## 2b. Cycle de vie
- **Naissance** : un couple de lutins adultes dans une **maison** avec un lit libre, village nourri et moral correct → chance de naissance (`data/population.json`).
- **Âges** : bébé → **enfant** → adulte → ancien. Un enfant ne travaille pas : il joue, mange et **va à l'école**.
- Ce que l'enfant apprend décide de ce qu'il pourra devenir (§3b).
- **Validé** : les anciens **meurent de vieillesse** (cimetière ; leur expérience peut être transmise en étant maître d'école).

## 3. Métiers
- **Validé** : le métier de base dépend de **l'outil** porté (hache = bûcheron, pioche = mineur…). Les outils se fabriquent → l'économie contrôle la main-d'œuvre.
- Métiers de base : voir `data/jobs.json` — porteur (sans outil), bûcheron, mineur, terrassier, bâtisseur, cueilleur, pêcheur, chasseur, fermier, menuisier, tailleur de pierre, forgeron, cuisinier, **tisserand** (navette), **meunier** (fléau), **boulanger** (pelle à pain).
- Les lutins gagnent de l'**expérience** dans leur métier → travaillent plus vite.
- **Validé — métiers connus** : chaque lutin garde la liste des métiers qu'il a pratiqués, chacun avec **son niveau et sa jauge d'XP**
  (ex. bûcheron niv. 3, mineur niv. 2, fermier niv. 5). Passer à un **métier de base** est libre : métier jamais pratiqué → niveau 1,
  métier déjà connu → il reprend son niveau. La fiche du lutin affiche ces métiers comme les aptitudes.
- **Validé — outil visible seulement en action** : le lutin ne tient son outil que pendant le geste (couper, creuser…) ; au repos, mains vides.
- **Validé** : le chasseur utilise un **fusil à silex** (pas d'arc).

### Panneau d'affectation (gestion automatisée)
- Chaque **bâtiment de travail** (atelier, scierie, ferme, mine, cuisine, école…) a des **postes** (nombre de places).
- **Panneau d'affectation** : liste des bâtiments × lutins, on **attribue un lutin à un bâtiment** d'un tap (ou glisser-déposer).
- Un lutin affecté : récupère **automatiquement** l'outil adapté en réserve, travaille dans ce bâtiment en priorité, y retourne chaque jour.
- Mode « auto » par bâtiment : le jeu remplit les postes vides avec les lutins libres les plus compétents.
- Les lutins non affectés font les tâches générales (porter, récolter les zones désignées, bâtir).
- Alertes : « Scierie : 1 poste vide », « Pas de hache en réserve pour le bûcheron affecté ».

## 3b. Éducation, formation et recherche
- **École** (bâtiment, avec un **maître** affecté) : les enfants y vont le jour ; ils accumulent des **aptitudes** (savoir, force, adresse) selon les cours choisis.
- À l'âge adulte, les aptitudes ouvrent l'accès aux **centres de formation** :
  | Centre | Forme des | Rôle |
  |---|---|---|
  | **Bibliothèque / académie** | **Chercheurs** | produisent des points de recherche → débloquent les **technologies** |
  | **Atelier de maître** | Artisans experts | recettes avancées, meilleure qualité |
  | **Caserne** *(Phase 2)* | **Soldats** (guerrier, archer) | défense, guerre |
  | **Herboristerie** | **Guérisseurs** | soignent les blessés avec des **potions** faites de **plantes médicinales** récoltées (+ eau) |
- Les métiers spécialisés ne s'obtiennent **que par l'éducation** (pas par un simple outil).
- Un adulte non formé peut suivre une formation courte (moins efficace qu'un enfant éduqué).

### Technologies (Phase 1 : arbre court)
- Les chercheurs accumulent des points ; le joueur choisit la prochaine technologie (`data/technologies.json`).
- Exemples : charrue (rendement agricole), moulin (farine plus rapide), maçonnerie (pierre taillée, tours), fours à briques, fer forgé (outils durables), écriture (école améliorée).
- Phase 2 : technologies militaires.
- **Validé : pas de mages ni de magie** (ton murim réaliste). Le soin passe par le **guérisseur**.

## 4. Récolte (même logique que Castle Story)
- Menu **Récolter** (à côté de Construire) : **couper** des arbres, **creuser** (trou, **mine**, **puits**), **cueillir**, **chasser**, **pêcher**.
- **Validé — zone en cercle** : un tap pose un cercle dont le **rayon se règle de 1 à 20 cases** ; **toutes** les ressources
  du bon type à l'intérieur sont sélectionnées (arbres, buissons, lin sauvage, gibier…). Creuser : sélection en 3D (bloc, cube, puits).
- **Validé — tâches assignables** : chaque ordre de récolte ou de chasse apparaît dans le **tableau des tâches** ; on peut y
  **assigner des lutins précis** (sinon les lutins du bon métier la prennent d'eux-mêmes).
- Désigner = des ordres sur un **tableau de tâches** ; les lutins du bon métier les prennent d'eux-mêmes.
- Pêche : poste de pêche au bord de l'eau. Chasse : zone de chasse (fusil à silex) → viande et peaux.
- Creuser : sélection en 3D, **bloc par bloc** ou par cube de 4 ; les couches inférieures se découvrent en creusant.
- Ressources **physiques** : elles tombent au sol, les porteurs les ramènent en **réserve**.

## 5. Construction (le cœur)
### Pose au doigt « à la Minecraft »
- **Tap sur la face d'un bloc** → un **bloc-plan** (fantôme bleu) apparaît collé à cette face.
- Choix du matériau dans la barre (bois, planche, pierre, pierre taillée, brique, chaume…).
- **Glisser** depuis une face → ligne de blocs ; mode **remplir** (rectangle) ; mode **mur** (hauteur réglable).
- **Retirer** : outil gomme (plan annulé, ou bloc construit marqué « à démolir »).
- **Curseur d'étage** : masque tout ce qui est au-dessus d'un niveau pour voir et construire à l'intérieur.
- **Gabarits** (plus tard) : tour, rempart, escalier, maison — enregistrables par le joueur.

### Ce sont les lutins qui bâtissent
- Les plans créent des tâches : les porteurs apportent les blocs, les **bâtisseurs** les posent.
- Règle de solidité Phase 1 (simple) : un bloc doit toucher un autre bloc solide. Pas d'effondrement en Phase 1.

### Routes
- **Validé** : **route en terre** (terre tassée, ×1,3 de vitesse) et **route pavée** (pierre, ×1,6), posées **à plat sur le sol**
  case par case (glisser = tracé), comme un champ. Les lutins préfèrent les routes dans leurs trajets (`data/blocks.json` › speed_mult).

### Constructions de départ
- Dès le début : **tente** (3 peaux + 2 bûches, **1 lutin par tente**), feu de camp, zone de réserve, établi de menuisier (`data/buildings.json`).
- Ensuite : puits (creusé jusqu'à la nappe), moulin, four à pain, rouet, métier à tisser, puis maisons en blocs.

### Objets et pièces
- **Objets** placés sur les blocs : lit, foyer, table, coffre, étagère, établis, porte, fenêtre, torche, échelle.
- Un volume **fermé** (murs + toit) = une **pièce**, typée selon ses objets (`data/rooms.json`) : maison, dortoir, atelier, cuisine, réserve.
- Une pièce chauffée et meublée donne du moral et protège du froid.
- **Type de pièce** (1.4.3) : la règle remplie de plus haute priorité ; plus d'objets que le minimum ne change rien, remplir une règle plus haute change la pièce (chambre + râtelier = garnison).
- **Construire › Pièces** (1.4.2) : un bouton par sorte de pièce ; il déroule ce qu'il faut pour qu'elle soit reconnue et les objets qui conviennent (plus les portes). Le menu Meubles reste complet.
- **Gravité** (1.4.2) : un lutin dont le sol disparaît tombe jusqu'au premier sol (`population.json` › movement.fall_speed) ; emmuré par un bloc, il remonte dessus.
- **Curseur d'étage** : ce qui est au-dessus de la coupe (lutins, objets, portes, animaux, plantes) est caché et ne se sélectionne plus ; on touche ce qui est dessous (sous-sols, étages).

## 6. Agriculture
- **Validé : champs posés case par case**, comme une construction (case de champ sur terre ou herbe) : forme libre.
- On choisit la **culture par case** : **blé**, **orge**, **lin**, **pomme de terre** (`data/crops.json`).
- Rendements **réalistes** (≈ 1 grain semé pour 3 récoltés ; pomme de terre 1 → 5) ; × fertilité, niveau du fermier ; rien ne pousse l'hiver.
- Les **tiges** des céréales donnent la **paille** (chaume des toits, litières).
- Lin sauvage à cueillir au début, puis cultivé. **[Plus tard]** élevage : moutons (laine), poules (œufs).

## 7. Production (chaînes)
- Sur des **établis** avec liste de commandes (« faire 20 planches », « garder 50 pains en stock »).
- Bûche → planches ou poutres ; pierre → pierre taillée ; argile → briques ;
  **blé/orge → moulin (farine) → four (pain, avec eau du puits)** ; minerai + charbon → lingot → outils ;
  **lin → rouet (fil) → métier à tisser (tissu) → vêtements** ; peaux → tentes ou cuir ; poisson/viande → repas.
- Bonus si l'établi est dans une pièce du bon type (atelier, cuisine).

## 8. Gestion et objectifs (partie longue)
- **Validé — cloche d'alerte** (bouton court sur la fiche et la barre du haut) : choisir **Mobiliser** (prendre les armes, point de rassemblement)
  ou **Se cacher** (courir à l'abri). **Validé : dès le Bac à sable** (loups, ours), puis contre les orcs en Phase 2.
  **Mobiliser** = les adultes enfilent l'**uniforme de mobilisation** (tunique bleue, chapel de fer, baudriers) et prennent fusil ou lance.
- Ressources affichées en haut : **Nourriture** (= total de tous les aliments, détail dans un menu déroulant), bois, pierre, fer, **or** (échanges).
- Tableau de bord : stocks, production/consommation par jour, lutins, moral, alertes (famine, froid, plus d'outils).
- **Rangs** : Campement → Hameau → Village → Bourg. Chaque rang débloque matériaux, objets, métiers.
- Objectifs facultatifs proposés au fil de la partie (« construire une tour de 20 blocs », « nourrir 30 lutins un hiver »).

## 9. Ajouts v1.0 (validés par Ashura)
- **Fabrication complète** (`data/recipes.json`, 70 recettes) : verre et fioles (sable + charbon), fer → lingots → outils et armes,
  bois → planches/poutres, meubles à l'**atelier d'ébéniste**, décorations (lanterne, tapis, pots, **fanions** muraux et sur poteau), teintures.
- Ressources naturelles : baies, champignons, plantes médicinales, lin sauvage, roseaux ; sable, argile, charbon, fer, **or** dans la roche.
- **Faction** (`data/faction.json`) : nom, devise, couleurs, emblème (forme, partition, symbole) ; servira aux royaumes en Phase 2.
- **Commerce** (`data/trade.json`) : marchand ambulant tous les 4 jours ; achat/vente contre de l'or.
- **Son** (`data/audio.json`) : musiques de fond, ambiances selon ce que regarde la caméra et le zoom (forêt, eau, nuit, vent, feu), bruitages.
- **Moral** : logement et décoration de la pièce (`rooms.json` › decor), froid.

# PHASE 2 — MODE AVENTURE ROYALE (à détailler après la Phase 1)
- Départ avec **3 à 4 lutins**, un roi/une reine lutin à protéger.
- **Orcs** rouges grassouillets : camps sur la carte, raids nocturnes, sièges avec béliers et échelles.
- **Fiche de guerrier** : techniques de combat (niveaux), ennemis vaincus, **réputation** avec titres, et **grades** :
  Recrue → Soldat → Capitaine → Commandant → Général. Ton inspiré du **murim** (maîtres, techniques, légendes) **sans magie abusive**.
- **Équipement des soldats** (`data/equipment.json`) : **arme** (lance, épée courte, **fusil à silex** + balles et poudre),
  **armure** (tissu matelassé, **cuir**, **fer** : plus de défense, moins de vitesse), **uniforme** aux couleurs du village (+moral).
  Ateliers liés : **armurerie** (lances, épées, armures de fer), **atelier d'arquebusier** (fusils, munitions),
  **tannerie-sellerie** (cuir, armures de cuir, métier **tanneur**), **atelier de couture** (gambisons, uniformes, vêtements).
- Combat : **soldats** (lanciers, fusiliers…) formés à la caserne (§3b), ordres de groupe, défense par étages, créneaux.
- **Destruction et effondrement** des blocs non soutenus (sièges spectaculaires).
- **Carte régionale** : autres royaumes lutins (IA), tribus orques, provinces à prendre.
- **Diplomatie** : émissaires, alliances, tributs, commerce, déclarations de guerre.
- But de partie : unifier la région / devenir Haut-Roi. **[À VALIDER]**

## 10. Ajouts v1.1 (demandés par Ashura)
- **Ordres directs** : toucher un lutin ouvre la barre d'ordres (Auto, Construire, Creuser, Charrette, ✕). Tant qu'elle est
  ouverte, chaque toucher donne un ordre (arbre → couper, plante → cueillir, animal → chasser, sol → aller ici et attendre
  `orders.hold_s`). Les ordres de travail sont des tâches réservées au lutin et prioritaires.
- **Charrette** : un lutin la tire jusqu'à l'endroit choisi ; la réserve principale suit.
- **Réserves** : zones au sol avec filtre (tout, catégories ou objets). Le stock reste commun ; la zone décide où chaque
  ressource est déposée ou prise (la plus proche qui l'accepte, sinon la charrette).
- **Royaume** : titres (promouvoir / rétrograder, bonus de moral), seigneur (salle du trône = trône + fanion dans une pièce
  fermée), prison (cages en bois, évasion possible ; cages en fer), impôts (4 niveaux), lois (couvre-feu, rationnement,
  jour de fête, corvée, service militaire), diplomatie avec 3 voisins (cadeau, accord commercial = meilleurs prix, paix,
  guerre, insulte). Guerre sans effet avant l'Aventure Royale.
- **Soldats** : métier « soldat » sans tâche civile, uniforme aux couleurs de la faction ; places = 2 + 1 par lit de
  garnison (pièce fermée avec ≥ 3 lits, un coffre, un râtelier d'armes). Libres, ils s'entraînent sur le « Sol
  d'entraînement » (XP de combat).
- **Unités** : un capitaine + jusqu'à 11 lutins ; formations ligne, colonne, carré, coin ; ordres Aller à, Attaquer
  (armes prises, combat autour du point), Tenir, Rentrer, Dissoudre.
- Valeurs : `data/realm.json`.

## 11. Phase 2-3 (v1.2, demandées par Ashura)
- **Configuration** (`data/difficulty.json`) : Bac à sable ou Aventure Royale ; carte petite (256²), moyenne (×2),
  grande (×5), gigantesque (×15) ; difficulté (raids, PV et dégâts ennemis, agressivité de l'IA, chariot) ;
  0 à 3 voisins ; orcs oui/non ; un raid tous les 50/100/150/200 jours.
- **Orcs** (`data/military.json`) : camps dans les forêts denses loin du départ, garnison qui revient ; raids vers le
  village ; ils contournent le terrain mais **cassent les murs bâtis** ; ce qui n'a plus d'appui s'effondre.
  Un camp sans défenseurs avec un lutin armé à côté est détruit (butin).
- **Défense** : créneau (−50 % de dégâts, +2 de portée), hauteur (+0,4 de portée par bloc), soldats de garnison
  équipés qui tirent sans quitter leur poste, armures portées (protection = défense × 5 %).
- **Voisins** (`data/factions.json`) : lutins jaunes (Pierrefeu), rouges (Braise), vert clair (Val Clair) ; maisons
  posées dans la grille ; IA : richesse, population, soldats, expansion de territoire, déclaration de guerre si la
  relation est très basse, raids, proposition de paix après 40 jours ; conquête = village vidé de ses soldats et
  occupé par des lutins armés → territoire, or et 3 villageois. Victoire : plus de camp d'orcs, voisins conquis ou alliés.
- **Territoires** : zones de 16 × 16 ; borne de territoire (20 or) ; brouillard de guerre : la carte et les autres
  factions se découvrent en explorant ; tour de guet = vue sur 5 zones.
- **Éclaireurs** : métier plus rapide ; ordre « Explorer » (vers la zone inconnue la plus proche, camp la nuit) ;
  « Base » pour rentrer ; une unité peut explorer.
- **Carte** : minicarte + grande carte (relief, territoires, villages, camps repérés, minerais près de la surface,
  marqueurs ★ ⚑ ⚒ ⚠ ⌂ ✚).
- **Religion** (`data/religion.json`) : chapelle, église, autel, cloche ; prêtres (offices = foi), mariages (plus
  fréquents avec un lieu de culte ; seuls les couples mariés ont des enfants) ; prêtre → cardinal → chef de culte ;
  religion personnalisée (nom, symbole, 2 dogmes) ; prédication chez les voisins, recrutement à 100 % de foi.
- **Débug** : 5 touchers en 3 s dans le coin haut-droit de l'accueil → menu débug (accueil et ⚙ en partie).

## 12. Ajouts v1.3 (demandés par Ashura)
- Formes de blocs, cheminée et conduit, remparts avec/sans meurtrière, pont (tablier, piliers), herse 2 × 3 et
  pont-levis 1-4 × 1-4 (dialogue, cadenas, animation).
- Meubles, tapis, tapisseries, lumières (torches, braseros), loisirs (jeux, bar ; bière, vin).
- Chevaux (capture, monture ×2,2, paille), écurie (mangeoire, abreuvoir, sol en paille), fiche des animaux.
- Champs avec aperçu + Valider ; lits et chambres attribuables ; voisins qui démarrent comme le joueur et grandissent.
- Menu Jouer, 5 emplacements, nouvelle partie simple/avancée, tutoriel à missions (`data/missions.json`), Info / Retour.

## 13. Ajouts v1.3.1
- Bâtiments = pièces (règles dans `data/rooms.json`, affichées dans le Guide) ; seule la tour de guet est un bâtiment
  entier. Portes en « gates » (verrou = bloc invisible solide). Cimetière en zone. Créneau = demi-bloc par défaut.
  Fenêtres (formes 10-12). Catapulte (`data/military.json › catapult`). Cavalerie (`population.json › combat.cavalry`).

## 14. Ajouts v1.3.2
- **Végétation** : fiche au toucher (ressources, couper, cueillir, enlever) ; ordre « Enlever » en cercle (`Clearing`).
- **Objets** : un objet occupe tout son volume (taille × sens) pour la pose, la fiche et la gomme ; sens de pose ⟳.
- **Élevage** (`Livestock`, data/animals.json › cow, pig, livestock) : achat / vente au marchand, repas quotidien,
  produit (lait), petits, abattage. Clôtures = bloc invisible solide sur 2 de haut ; portillon = porte qui bloque fermée.
- **Eau** (`WaterFlow`, world.json › water_flow) ; **terraformation** (`Terraform`, world.json › terraform).
- **Ateliers** : file de commandes ordonnée (faire N, garder N, en continu), retrait automatique des commandes finies.
- **Logement** : tentes 1 ou 2 adultes + `child_slots` enfants ; naissances possibles en tente ; loger une famille.
- **Unités** : places uniques alignées sur la grille (4 directions), formation double ligne ; barre d'ordres à symboles.
- **Stockage** : tas visibles de 50 par case (resources.json › piles) ; râteliers d'armes filtrés (fusils, lances, tout).

## 15. Ajouts v1.4
- **Unités** (`Units`, `UnitSetup`, `UnitCamp`) : type, arme et monture par unité / par soldat, catapulte servie,
  commandant, lieutenants et sous-unités (+1 tous les 5 niveaux de Commandement), cuisinier, repos, entraînement.
- **Soldats** (`Soldiering`, military.json › soldiers) : force / agilité / robustesse, compétences Commandement et
  Diplomatie, bonus du commandant et du chef.
- **Diplomatie** (`Diplomacy`, realm.json › diplomacy.levels / actions), diplomate, charisme ; école : éloquence et
  cours du soir.
- **Établissements** (`Settlements`, realm.json › settlements) : villages, villes, règles de ville.
- **Bandits** (`Bandits`, military.json › bandits), **combats PNJ** (`NpcCombat`).
- **Modes** : Bataille (`Battle`, générateur `preset`), Campagne Impériale (`WorldStreamer`, world.json › streaming,
  `RivalBuilder` et factions.json › schemas / build_order / ai_rules).
- **Interface** : barre par catégories (`MenuCategories`), statistiques, villages, gérer l'unité, bataille.

## 16. Ajouts v1.5 (demandés par Ashura)
- **Fluidité** : A* sur clés entières (`NavHeap`), voisins lus une seule fois, poches fermées détectées tout de
  suite (`NavPocket`, cache vidé à chaque bloc), balades sans recherche (`Pathfinder.stroll`) pour lutins et animaux,
  pause de 3 s après un chemin impossible, besoins mis à jour une fois par seconde, gravité seulement si quelque chose
  a changé ; vue : pièces fusionnées (`MeshMerge`, 5 appels de dessin par lutin), détail selon la distance
  (graphics.json › lod). Mesures : tick à 30 lutins 6,2 → 1,7 ms ; à 100 lutins 6,8 → 3,8 ms (PC cloud, archipel avec pirates).
- **Monter le camp** (`FieldCamp`, military.json › field_camp) : feu au centre, tentes en cercle, torches
  provisoires, coffre (provisions) ; quartier libre jusqu'au prochain ordre ; 2 équipes de gardes (1 à 10 chacune)
  au bord du camp ; chasseur, cuisinier, médecin avec compétences Chasse, Cuisine, Médecine qui progressent.
- **Armes** : épées courte et longue, gambison, cuir, mailles, plates (fabriquées, portées, visibles) ; **canon**
  (military.json › cannon, même code que la catapulte : `Catapults.KINDS`) ; **chariot** (`Wagons`, military.json ›
  wagon : 120 objets, déchargé au camp, au navire ou à la réserve).
- **Navires** (`ShipDesign`, `Ships`, `ShipCrew`, `ShipCombat`, `WaterNav`, naval.json) : plan de 5 à 30 blocs,
  armature 1 à 4, éléments au choix, coût et travail ; chantier naval + charpentiers de marine (`ship_work`) ;
  débug « Navires instantanés » ; équipage par postes (hamacs = matelots, capitaine en cabine) ; ordres aller /
  attaquer / accoster / ancre ; bordées, compétence Artillerie, naufrage. Modèle procédural `ShipModel` (entier,
  coupe, couches, avancement du chantier). Pontons = bloc `pontoon` (demi-dalle haute, posé à la surface).
- **Pirates** (`Pirates`, naval.json › pirates) et **ports** (`Ports`, naval.json › ports) : ports marchands
  sur les côtes (vendre / acheter), capitainerie du joueur (navires marchands qui ouvrent le commerce).
- **Barques** (`Rowboats`, naval.json › rowboat) : navires « boat » de 4 places ; 1 + longueur/10 par navire,
  mises à l'eau, hissées en rejoignant le navire ; **bancs de poissons** (`FishSchools`, naval.json › fish :
  saumon côtier, morue et hareng au large), pêche depuis la rive (tâche « fish ») ou en barque ; 6 plats.
- **Cartes** (world.json › layouts, `WorldGenerator.layout`) : vallée, archipel, deux continents, grand fleuve.
- **Animaux** : buffle sauvage, dinde (animals.json, `WildModels`).

## Questions ouvertes
1. Carte aléatoire, ou aussi des cartes dessinées à la main ? (par défaut : aléatoire seedée)
