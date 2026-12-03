# HunterHunter Forever — correctifs WoW Forever, compatibilité EllesmereUI et localisation française

Ce document décrit les modifications apportées à HunterHunter Forever 0.1.2 (auteur d'origine : sleepyheeaad, licence MIT ; projet d'origine : [HunterHunter sur CurseForge](https://www.curseforge.com/wow/addons/hunterhunter)) pour le faire fonctionner correctement sur le client WoW Forever (interface 16001), en particulier avec un client français.

Fichiers modifiés : `HunterHunter.lua`, `Ammunition.lua`, `Localization.lua`, `ForeverUICompat.lua`, `HunterHunterForever.toc`. Aucun autre fichier de l'addon n'a été touché.

## 1. API supprimées ou déplacées dans le client Forever

Le client Forever repose sur le moteur moderne. Plusieurs fonctions héritées de Vanilla n'existent plus, ou ont été déplacées dans des espaces de noms `C_*`. L'addon d'origine les appelait directement, ce qui provoquait des erreurs `attempt to call a nil value`.

| Ancienne API | Situation sur Forever | Traitement |
|---|---|---|
| Événements `CRAFT_SHOW`, `CRAFT_UPDATE` | Inconnus du client | Enregistrement via `pcall` ; le reste du fichier se charge |
| `GetNumCrafts`, `GetCraftInfo` (fenêtre de dressage) | Absentes | Déjà protégées dans le code d'origine ; le scan de la fenêtre de dressage est inactif |
| `ContainerFrame_Update` (hook des sacs) | Absente | Hook sur `OnShow` et `UpdateItems` de `ContainerFrame1..N` et `ContainerFrameCombinedBags` |
| `CharacterBagNSlotCount`, `…IconTexture` | Remplacés par `button.Count`, `button.icon` | Repli sur les champs du bouton |
| `UnitDebuff` | Absente | `C_UnitAuras.GetDebuffDataByIndex`, avec repli sur `UnitDebuff` |
| `GetPetHappiness` | Absente ; la valeur d'humeur est restreinte aux addons | `UpdateDisplay` ne s'interrompt plus ; l'humeur s'affiche `-` |
| `GetPetLoyalty` | Remplacée par `C_PetInfo.GetPetLoyalty()` | Repli automatique ; le niveau est extrait du texte renvoyé |
| `GetPetTrainingPoints` | Remplacée par `C_PetInfo.GetPetTrainingPoints()` | Repli automatique ; même format de retour (total, dépensés) |
| `GetPetFoodTypes` | Remplacée par `C_PetInfo.GetPetFoodTypes()`, qui renvoie une table | Repli automatique ; les deux formats (liste ou table) sont acceptés |
| `HasPetSpells`, `GetSpellBookItemName`, `GetSpellBookItemTexture` | Remplacées par `C_SpellBook.HasPetSpells` et `C_SpellBook.GetSpellBookItemInfo(index, Enum.SpellBookSpellBank.Pet)` | Nouvelle API en priorité, ancienne en repli |
| `UnitStat("pet", n)` | Renvoie 0 (statistiques restreintes) | Aucun correctif possible côté addon |

Exemples de valeurs relevées en jeu sur un client français :

- `C_PetInfo.GetPetLoyalty()` → `"(Niveau de loyauté 6) Meilleur ami"`
- `C_PetInfo.GetPetTrainingPoints()` → `160, 154`
- `C_PetInfo.GetPetFoodTypes()` → `{ "Viande", "Poisson", "Fromage", "Pain", "Champignon", "Fruit" }`
- `C_SpellBook.HasPetSpells()` → `18` ; `Enum.SpellBookSpellBank` → `{ Pet = 1, Player = 0 }`

Les appels aux API de familier passent par une fonction `SafeCall(fn, ...)` qui vérifie l'existence de la fonction et l'exécute dans un `pcall`.

### Valeurs secrètes

Dans certains contextes, le client Forever renvoie des « valeurs secrètes » : l'addon reçoit une valeur, mais toute comparaison ou opération arithmétique sur celle-ci provoque une erreur du type `attempt to compare … (a secret number value, while execution tainted by 'HunterHunterForever')`. Cas rencontrés : `UnitCreatureType("target")` (identifiant du type de créature) et `UnitRangedAttackPower("player")`.

Correctifs :

- `HunterHunterForeverUI.IsSecret(value)` (`ForeverUICompat.lua`) utilise `issecretvalue()` si le client la fournit, sinon un test protégé par `pcall` ;
- `HunterHunterForeverUI.IsBeast()` considère une cible au type secret comme « pas une bête » ;
- `ForeverCompat.Plain(...)` (`HunterHunter.lua`) remplace par `nil` toute valeur secrète. Elle est appliquée à toutes les lectures de statistiques d'unité des fiches familier et cible (puissance d'attaque, dégâts, armure, vitesse d'attaque, bonus aux sorts, statistiques primaires, résistances, vie, niveau, nom, classification) et à `UnitCreatureFamily`. Une valeur secrète s'affiche `-`.

Protections préventives, ajoutées d'après l'[aide-mémoire de l'API WoW Forever](https://wowforeverguides.com/fr/addons/api-cheatsheet) (WoW Forever Guides) pour des cas qui n'ont pas encore provoqué d'erreur :

- **Booléens secrets.** Un booléen secret ne peut pas être testé (`if`, `and`, `or`, `not`), et `UnitExists` fait partie des fonctions concernées. `ForeverCompat.Flag(value, whenSecret)` renvoie une valeur prudente quand le booléen est secret : cible absente pour `UnitExists`, cible considérée comme un joueur pour `UnitIsPlayer` et `UnitPlayerControlled`, unités différentes pour `UnitIsUnit`. Le cas échéant, la fiche cible ne s'ouvre pas au lieu de provoquer une erreur.
- **Auras en combat.** Les données d'aura ne sont pas lisibles en combat ; l'identifiant comparé par `TargetHasBeastLore` passe par `ForeverCompat.Plain`.
- **Événements de sort.** `castGUID` et `spellID` des événements `UNIT_SPELLCAST_*` (détection de Dressage des bêtes, sort 1515) passent par `ForeverCompat.Plain`. Guidelime a corrigé le même problème sur `UNIT_SPELLCAST_SUCCEEDED` dans sa version 6.000.
- **GUID.** Les lectures de `UnitGUID` passent par `ForeverCompat.Plain` avant le découpage de la chaîne.

### Descriptions des techniques

`GetAbilityDescription` utilise `C_Spell.GetSpellDescription` quand l'ancien global `GetSpellDescription` est absent. Les descriptions viennent alors du client, donc dans sa langue, au lieu du texte anglais intégré à l'addon.

## 2. Bugs indépendants de Forever

**Ordre d'initialisation des SavedVariables.** `InitializeAddon()` est appelée explicitement à la fin de `HunterHunter.lua`, donc avant que WoW ne charge les SavedVariables (le client exécute les fichiers de l'addon, charge ensuite ses SavedVariables, puis déclenche `ADDON_LOADED` ; voir l'[aide-mémoire de l'API](https://wowforeverguides.com/fr/addons/api-cheatsheet#savedvariables-load-order-and-the-betas-restore-bug)). Le chargement remplace ensuite `HunterHunterForeverDB` par la sauvegarde, et l'initialisation n'est pas refaite (`RunOnce`). Une sauvegarde incomplète, par exemple écrite lors d'une session où l'addon plantait au chargement, laissait `petOrigins` à `nil` et provoquait une erreur au survol du familier. Correctif : les sous-tables `petOrigins` et `hunterPetAbilities` sont recréées à `ADDON_LOADED`, et `GetPetClassifications` tolère leur absence.

**Variables d'expérience non initialisées.** `currentXP` et `currentXPMax` restaient à `nil` si `UpdateDisplay` s'interrompait avant de les lire, d'où une erreur de comparaison dans `ShowPetInfo`. Elles sont désormais initialisées à 0.

**Fiche « bête sauvage » affichée sur son propre familier.** `ShowTargetInfo` excluait les joueurs mais pas les créatures qu'ils contrôlent. Ajout de `UnitPlayerControlled("target")` à la condition d'exclusion.

**Fenêtres coupées en bas d'écran.** Les fiches familier et cible s'ouvrent près du curseur sans vérifier la place disponible. Ajout de `SetClampedToScreen(true)`.

**Ouverture et fermeture de la fiche du familier.** Dans la version d'origine, survoler et cliquer appelaient tous deux `PinPetInfo`, qui épingle la fiche, et la fonction branchée sur `OnLeave` était vide : la fiche ne se fermait qu'avec un clic dans le monde ou la touche Échap. Nouveau comportement :

- **survol** du cadre du familier ou des barres : la fiche s'affiche sans être épinglée (`ForeverCompat.HoverPetInfo`) ;
- elle reste ouverte tant que la souris se trouve sur le cadre du familier, les barres ou la fiche elle-même, ce qui permet d'atteindre le bouton de paramétrage et les infobulles des techniques ;
- elle se referme 0,3 seconde après que la souris a quitté ces trois zones ; ce délai de grâce évite une fermeture pendant le trajet entre le cadre et la fiche (champ `hhOutsideSince`, réinitialisé à la fermeture) ;
- **clic** sur le cadre ou les barres : la fiche est épinglée comme auparavant, et ne se ferme qu'avec un clic dans le monde ou Échap.

`ForeverCompat.RefreshPetAnchor()` reçoit désormais deux gestionnaires distincts, un pour le survol et un pour le clic, appliqués aussi au cadre de familier d'EllesmereUI. Le texte d'aide « Familier » a été mis à jour dans les trois langues.

**Option « Ne pas afficher les fenêtres en combat ».** Nouvelle case à cocher dans la page Options (`HunterHunterForeverDB.hideInCombat`, désactivée par défaut). Quand elle est cochée, `ShowPetInfo` et `ShowTargetInfo` ne s'ouvrent pas tant que `InCombatLockdown()` est vrai, et les fenêtres déjà ouvertes se ferment à l'événement `PLAYER_REGEN_DISABLED`. La page Options passe de 430 à 480 pixels de haut pour accueillir la nouvelle ligne.

**Avertissement de pistage et raccourci clavier.** Nouveau fichier `Tracking.lua` (chargé avant `HunterHunter.lua`) et deux réglages dans la page Options :

- *Avertir en combat quand le pistage ne correspond pas à la cible* (`HunterHunterForeverDB.trackingWarning`, désactivé par défaut). Disponible seulement avec au moins un point dans le talent Pistage amélioré, détecté par son nom (anglais, français ou allemand). Sur Forever, les fonctions `GetNumTalentTabs`, `GetNumTalents` et `GetTalentInfo` n'existent pas : les talents utilisent le système d'arbres moderne, parcouru via `C_ClassTalents.GetActiveConfigID`, `C_Traits.GetConfigInfo`, `GetTreeNodes`, `GetNodeInfo`, `GetEntryInfo` et `GetDefinitionInfo` (sort 24293 relevé en jeu). Le rang est mis en cache et recalculé à l'événement `TRAIT_CONFIG_UPDATED`. En combat, à l'entrée en combat et à chaque changement de cible attaquable, le type de créature (`UnitCreatureType`) est comparé au pistage actif (`C_Minimap.GetTrackingInfo`, ou `GetTrackingTexture` en repli). En cas d'écart, et si le pistage adapté est connu, un message s'affiche (`RaidNotice_AddMessage`) avec un son d'alerte de raid, une seule fois par cible et par combat.
- *Touche pour le bon pistage* (`HunterHunterForeverDB.trackingKey`). Lancer un sort est une action protégée : la touche est liée (`SetOverrideBindingClick`) à un bouton sécurisé `HunterHunterTrackingButton` dont le sort est préparé hors combat, à chaque changement de cible. En combat, les attributs sécurisés ne peuvent pas changer : la touche lance le pistage préparé avant le combat. Clic sur le bouton de réglage puis appui sur une touche (avec Maj, Ctrl, Alt) pour la définir, Échap pour annuler, clic droit pour l'effacer.

Correspondance type → sort : bête 1494, draconien 19879, démon 19878, élémentaire 19880, géant 19882, mort-vivant 19884, humanoïde 19883. Un type secret ou sans pistage (bestiole, machine…) est ignoré. La page Options passe à 560 pixels de haut.

En combat, le type de créature, l'existence de la cible, son caractère attaquable, son GUID et l'état actif du pistage peuvent être secrets. Ces valeurs sont lues à chaque changement de cible hors combat et conservées ; en combat, une valeur secrète est remplacée par la dernière valeur lue pour la même cible. La vérification est exécutée dans un `pcall`. La commande `/hhpistage` (ou `/hhtracking`) affiche chaque condition et la raison du dernier arrêt de la vérification.

## 3. Compatibilité EllesmereUI

EllesmereUI remplace les cadres d'unité Blizzard et range `PetFrame` dans un cadre invisible (`EllesmereUIUnitFrames_Hider`). Les barres de l'addon, créées comme enfants de `PetFrame`, étaient donc masquées, et la fiche ne pouvait plus s'ouvrir au survol.

Modifications :

- les barres d'expérience et de loyauté sont rattachées à `UIParent` et seulement positionnées sous le cadre de familier actif ;
- `ForeverCompat.GetPetAnchor()` renvoie `EllesmereUIUnitFrames_Pet` s'il existe, sinon `PetFrame` ;
- `ForeverCompat.RefreshPetAnchor()` est appelée à chaque rafraîchissement de `UpdateDisplay`, ce qui gère un cadre créé tardivement ; elle pose les hooks `OnEnter` (survol), `OnLeave` et `OnMouseDown` (épinglage) une seule fois par cadre ;
- la fermeture automatique de la fiche teste la position de la souris sur le cadre actif ;
- les barres ne s'affichent que si le cadre de familier actif est visible.

Limite : l'animation de découverte reste accrochée au portrait Blizzard et ne s'affiche pas avec EllesmereUI.

## 4. Localisation française

**Interface.** Ajout d'une section `frFR` dans `HunterHunterLocale` (`Localization.lua`), couvrant les 168 clés de la section anglaise. Ajout d'une table `HunterHunterZoneNamesFR` pour les noms de zones, d'un bouton « Français » dans la page Langue, et du français comme langue par défaut pour un client `frFR`.

**Données du client.** Sur un client français, le jeu renvoie les noms de familles, de techniques et de nourriture en français, alors que les tables de l'addon sont indexées en anglais ou en allemand. La table `ForeverCompat` contient :

- `families` : nom de famille français → anglais, appliqué via `ForeverCompat.UnitCreatureFamily()` à tous les appels de `UnitCreatureFamily` ;
- `abilities` : nom de technique français → anglais, appliqué au début de `CanonicalAbilityName()` ;
- `loyaltyLevels` et `LoyaltyLevel()` : extraction du niveau de loyauté depuis le texte de `C_PetInfo.GetPetLoyalty()` ;
- `familyNamesFR` et `abilityNamesFR` : tables inverses pour l'affichage en français ;
- `DataLanguage()` : la base de créatures n'existant qu'en anglais et en allemand, le mode français utilise les noms anglais (le catalogue reçoit cette langue via la dépendance `getLanguage`).

Autres ajustements : noms de nourriture français dans `FOOD_KEYS`, détection du message « Vous avez appris un nouveau sort » pour l'alerte de technique apprise, analyse de l'infobulle de Connaissance des bêtes en français (« apprivois… »), libellé « Puiss. d'attaque » raccourci pour tenir dans la colonne de la fiche.

**Traductions vérifiées en jeu** : familles Ours ; techniques Griffe, Grondement, Armure naturelle, Endurance supérieure et les cinq Résistances ; loyauté « Meilleur ami » ; nourriture.

**Traductions non vérifiées** : autres familles, techniques Morsure, Dérobade, Plongeon, Célérité, Rôder, Hurlement furieux, Souffle de foudre, Poison de scorpide, Bouclier de carapace ; titres de loyauté 1 à 5 ; noms de zones ; format exact du message de technique apprise.

## 5. Contraintes techniques

- **Limite de 200 variables locales.** Le bloc principal de `HunterHunter.lua` est proche de la limite de Lua 5.1 (200 variables locales actives). Tous les ajouts sont regroupés dans une seule table `ForeverCompat` ; ajouter une nouvelle variable `local` de premier niveau provoquerait une erreur `too many local variables`.
- **Validation.** Les trois fichiers Lua modifiés ont été vérifiés avec un compilateur Lua (`luac -p`). Les erreurs d'exécution ne peuvent se voir qu'en jeu.

## 6. Limitations connues

- Humeur du familier et statistiques primaires : non exposées aux addons par Forever.
- Scan de la fenêtre de dressage : inactif sans l'API Craft.
- Noms de créatures du catalogue : affichés en anglais en mode français.
- Origine des familiers apprivoisés avant l'installation de l'addon : inconnue.

## 7. Références

- [Aide-mémoire de l'API d'addon WoW Forever](https://wowforeverguides.com/fr/addons/api-cheatsheet) (WoW Forever Guides) : globaux supprimés, valeurs secrètes, ordre de chargement des SavedVariables, détection de Forever.
- [Secret Values](https://warcraft.wiki.gg/wiki/Secret_Values) (Warcraft Wiki).
- [Patch 12.0.0/API changes](https://warcraft.wiki.gg/wiki/Patch_12.0.0/API_changes) (Warcraft Wiki).

## 8. Commandes de diagnostic

Familier invoqué, dans le chat :

```
/dump GetPetHappiness, GetPetLoyalty, GetPetExperience, GetPetTrainingPoints
/dump C_PetInfo.GetPetLoyalty(), C_PetInfo.GetPetTrainingPoints()
/dump C_PetInfo.GetPetFoodTypes and C_PetInfo.GetPetFoodTypes()
/dump C_SpellBook and C_SpellBook.HasPetSpells and C_SpellBook.HasPetSpells(), Enum.SpellBookSpellBank
/run for i=1,C_SpellBook.HasPetSpells() do local s=C_SpellBook.GetSpellBookItemInfo(i,1) print(i,s.name,s.subName) end
/dump UnitStat("pet", 1), UnitStat("pet", 3)
```

`/fstack` permet d'identifier le nom d'un cadre d'interface (par exemple le cadre de familier d'une interface de remplacement).
