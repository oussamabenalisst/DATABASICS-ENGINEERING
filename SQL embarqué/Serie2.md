```sql
CREATE TABLE livre (
 id_livre INTEGER PRIMARY KEY,
 titre VARCHAR(80) NOT NULL,
 auteur VARCHAR(40) NOT NULL,
 annee INTEGER,
 disponibles INTEGER NOT NULL CHECK (disponibles >= 0) -- exemplaires en
rayon
);
CREATE TABLE adherent (
 id_adherent INTEGER PRIMARY KEY,
 nom VARCHAR(30) NOT NULL,
 prenom VARCHAR(30) NOT NULL,
 ville VARCHAR(30) -- peut être NULL
);
CREATE TABLE emprunt (
 id_emprunt INTEGER PRIMARY KEY,
 id_livre INTEGER NOT NULL REFERENCES livre(id_livre),
 id_adherent INTEGER NOT NULL REFERENCES adherent(id_adherent),
 date_emprunt DATE NOT NULL DEFAULT CURRENT_DATE,
 date_retour DATE -- NULL = livre pas encore rendu
);
CREATE SEQUENCE seq_emprunt START WITH 8; -- numérotation des emprunts
```

### Table livre

| id_livre | titre               | auteur        | annee | disponibles |
| -------- | ------------------- | ------------- | ----- | ----------- |
| 1        | Le Petit Prince     | Saint-Exupéry | 1943  | 3           |
| 2        | L'Étranger          | Camus         | 1942  | 2           |
| 3        | La Peste            | Camus         | 1947  | 0           |
| 4        | Les Misérables      | Hugo          | 1862  | 1           |
| 5        | Notre-Dame de Paris | Hugo          | 1831  | 2           |
| 6        | Bases de données    | Gardarin      | 2003  | 4           |

### Table adherent

| id_adherent | nom       | prenom  | ville  |
| ----------- | --------- | ------- | ------ |
| 1           | Ben Salah | Yasmine | Tunis  |
| 2           | Trabelsi  | Karim   | Sfax   |
| 3           | Mejri     | Salma   | Tunis  |
| 4           | Haddad    | Omar    | Sousse |
| 5           | Zouari    | Lina    | NUL    |

### Table emprunt

| id_emprunt | id_livre | id_adherent | date_emprunt | date_retour |
| ---------- | -------- | ----------- | ------------ | ----------- |
| 1          | 1        | 1           | 2026-10-01   | 2026-10-15  |
| 2          | 3        | 1           | 2026-10-20   | NULL        |
| 3          | 2        | 2           | 2026-10-05   | 2026-10-19  |
| 4          | 3        | 3           | 2026-11-02   | NULL        |
| 5          | 4        | 2           | 2026-11-03   | NULL        |
| 6          | 6        | 3           | 2026-11-10   | 2026-11-20  |
| 7          | 1        | 2           | 2026-11-12   | NULL        |

# Série n° 2 — SQL embarqué

## Exercice 1 — Questions de cours

### Q1 - Quel préfixe annonce une instruction SQL dans un programme C ?

- b) Le préfixe est `EXEC SQL`.

### Q2. Dans WHERE ville = :v_ville, :v_ville est :

- c) une variable hôte en entrée

### Q3. Quel fichier ecpg produit-il à partir de biblio.pgc ?

- b) biblio.o

### Q4. Avec ECPG, après un SELECT … INTO qui ne trouve aucune ligne, sqlca.sqlcode vaut :

- d) 100

### Q5. Quelle déclaration convient pour lire la colonne titre VARCHAR(80) ?

- c) char v_titre[81];

### Q6. Après un FETCH, la variable indicatrice d'une colonne vaut −1. Cela signifie que :

- a) la valeur lue est NULL

### Q7. La requête associée à un curseur est exécutée au moment du :

- b) OPEN

### Q8. Un SELECT … INTO dont la requête renvoie 3 lignes :

- c) provoque une erreur

## Exercice 2 — De l'écriture à l'exécution

### 1. Complétez le tableau des étapes de construction du programme biblio.pgc :

| Étape            | Outil / commande | Fichier en entrée | Fichier produit |
| ---------------- | ---------------- | ----------------- | --------------- |
| Précompilation   | proc             | biblio.pgc        | biblio.c        |
| Compilation      | gcc              | biblio.c          | biblio.o        |
| Édition de liens | gcc              | biblio.o          | biblio          |
| Exécution        | ./biblio         | biblio            | --              |

### 2. Écrivez les commandes Linux complètes qui construisent puis lancent biblio. Expliquez le rôle des options -I, -L et -lecpg.

```bash
gcc -I  -c biblio.c -o biblio.o
gcc -L  -lecpg biblio.o -o biblio
./biblio
```

### 3. Pour chaque message ci-dessous, indiquez à quelle étape il apparaît, sa cause probable et la correction :

| idErreur | Message affiché                                             |
| -------- | ----------------------------------------------------------- |
| a        | ERROR: syntax error at or near "FORM"                       |
| b        | undefined reference to 'ECPGconnect'                        |
| c        | ERROR: variable "v_nb" is not declared                      |
| d        | error: expected ';' before 'return'                         |
| e        | relation "livres" does not exist (le programme était lancé) |

- a : Étape de précompilation, cause probable : erreur de syntaxe dans le code SQL, correction : vérifier la syntaxe SQL dans le fichier .pgc.
- b : Étape de compilation, cause probable : la bibliothèque ECPG n'est pas correctement liée, correction : ajouter l'option -lecpg lors de l'édition de liens.
- c : Étape de compilation, cause probable : la variable v_nb n'est pas déclarée dans le code C, correction : déclarer la variable v_nb avant son utilisation.
- d : Étape de compilation, cause probable : un point-virgule manquant avant le mot-clé 'return', correction : ajouter le point-virgule manquant.
- e : Étape d'exécution, cause probable : la table "livres" n'existe pas dans la base de données, correction : créer la table "livres" ou vérifier le nom de la table utilisée dans le code SQL.

## Exercice 3 — Variables hôtes et indicatrices

### 1. Écrivez la section de déclaration (BEGIN … END DECLARE SECTION) permettant de lire toutes les colonnes d'une ligne de livre, ainsi que le nom, le prénom et la ville d'un adhérent. Ajoutez les variables indicatrices nécessaires, et seulement celles-là. Justifiez vos choix.

```c
EXEC SQL BEGIN DECLARE SECTION;
    // Variables pour la table livre
    int id_livre;
    char titre[81];
    char auteur[41];
    int annee;
    int disponibles;
    // Variables pour la table adhérent
    char nom[31];
    char prenom[31];
    char ville[31];

EXEC SQL END DECLARE SECTION;
```

```text
Justifiez vos choix :

- Les variables `id_livre`, `titre`, `auteur`, `annee`, et `disponibles` sont déclarées pour correspondre aux colonnes de la table `livre`. Les tailles des chaînes sont augmentées de 1 pour inclure le caractère nul de fin de chaîne.
- Les variables `nom`, `prenom`, et `ville` sont déclarées pour correspondre aux colonnes de la table `adherent`, avec des tailles également augmentées de 1 pour le caractère nul.

```

### 2. Chacun des extraits suivants est-il correct ? Si non, expliquez l'erreur et corrigez-la

```c
a) EXEC SQL SELECT titre INTO v_titre FROM livre WHERE id_livre = :v_id;
b) printf("Titre : %s\n", :v_titre);
c) EXEC SQL SELECT COUNT(*) INTO :v_nb FROM :v_table;
d) EXEC SQL SELECT ville INTO :v_ville, :i_ville
 FROM adherent WHERE id_adherent = 5;
e) char v_auteur[40];
f) v_titre = "La Peste";
g) EXEC SQL UPDATE livre SET disponibles = disponibles - 1
 WHERE id_livre = :v_id;
h) EXEC SQL SELECT titre INTO :v_titre FROM livre WHERE auteur = 'Hugo';

```

a) Correct. La syntaxe est correcte pour un SELECT INTO avec une variable hôte.
b) Correct. La syntaxe est correcte pour un printf avec une variable hôte.
c) Correct. La syntaxe est correcte pour un SELECT COUNT avec une variable hôte.
d) Correct. La syntaxe est correcte pour un SELECT INTO avec plusieurs variables hôtes.
e) Incorrect. La taille du tableau `v_auteur` doit être de 41 pour inclure le caractère nul de fin de chaîne. Correction : `char v_auteur[41];`
f) Incorrect. Les chaînes de caractères en C ne peuvent pas être assignées directement avec l'opérateur `=`. Il faut utiliser `strcpy`. Correction : `strcpy(v_titre, "La Peste");`
g) Correct. La syntaxe est correcte pour un UPDATE avec une variable hôte.
h) Correct. La syntaxe est correcte pour un SELECT INTO avec une variable hôte et une condition sur une colonne.

### 3. On veut enregistrer un nouvel adhérent (n° 6, « Kefi Ahmed ») dont la ville n'est pas connue. Écrivez les instructions C et SQL nécessaires, en utilisant une variable indicatrice en entrée.

```c
#include <stdio.h>
EXEC SQL INCLUDE sqlca;

EXEC SQL BEGIN DECLARE SECTION;
    int v_id_adherent = 6;
    char v_nom[31] = "Kefi";
    char v_prenom[31] = "Ahmed";
    char v_ville[31];
    short i_ville = -1;
EXEC SQL END DECLARE SECTION;
EXEC SQL INSERT INTO adherent (id_adherent, nom, prenom, ville)
    VALUES (:v_id_adherent, :v_nom, :v_prenom, :v_ville)
    USING :i_ville;
if (sqlca.sqlcode != 0) {
    printf("Erreur lors de l'insertion de l'adhérent : %d\n", sqlca.sqlcode);
} else {
    printf("Adhérent inséré avec succès.\n");
}
```

## Exercice 4 — Compléter un programme

```c
#include <stdio.h>
#include <stdlib.h>
EXEC SQL ①____________________;

int main(int argc, char *argv[])
{
EXEC SQL BEGIN DECLARE SECTION;
int v_id;
char v_titre[②____];
char v_auteur[41];
int v_dispo;
EXEC SQL ③____________________;

v_id = atoi(argv[1]);
EXEC SQL CONNECT TO bibliotheque USER etudiant;

EXEC SQL SELECT titre, auteur, disponibles
INTO ④________________________________
FROM livre
WHERE id_livre = ⑤________;

if (⑥______________________)
printf("Livre %d introuvable\n", v_id);
else if (v_dispo == 0)
printf("%s (%s) : aucun exemplaire disponible\n", ⑦________, v_auteur);
else
printf("%s (%s) : %d exemplaire(s) disponible(s)\n", v_titre, v_auteur, v_dispo);

EXEC SQL ⑧______________;
return 0;
}
```

### 1. Complétez les trous ① à ⑧

1. ① `INCLUDE sqlca;`
2. ② `81`
3. ③ `END DECLARE SECTION;`
4. ④ `:v_titre, :v_auteur, :v_dispo`
5. ⑤ `:v_id`
6. ⑥ `sqlca.sqlcode == 100`
7. ⑦ `v_titre`
8. ⑧ `DISCONNECT;`

### 2. Qu'affiche le programme pour ./livre 3, ./livre 6 et ./livre 9 ?

- Pour `./livre 3`, le programme affichera le titre, l'auteur et le nombre d'exemplaires disponibles pour le livre avec l'ID 3.
- Pour `./livre 6`, le programme affichera "Livre 6 introuvable" si le livre avec l'ID 6 n'existe pas dans la base de données.
- Pour `./livre 9`, le programme affichera le titre, l'auteur et le nombre d'exemplaires disponibles pour le livre avec l'ID 9, ou "Livre 9 introuvable" si ce livre n'existe pas.

### 3. Que se passe-t-il si on lance ./livre sans argument ? Proposez une correction

Si on lance `./livre` sans argument, le programme tentera de convertir un argument inexistant en entier avec `atoi(argv[1])`, ce qui entraînera un comportement indéfini (probablement une valeur de 0 ou un crash).
Correction : Ajouter une vérification du nombre d'arguments avant d'utiliser `argv[1]` :

```c
if (argc != 2) {
    fprintf(stderr, "Usage: %s <id_livre>\n", argv[0]);
    return 1;
}
```

### 4. Pourquoi n'a-t-on pas besoin de variable indicatrice dans ce programme ?

On n'a pas besoin de variable indicatrice dans ce programme car toutes les colonnes sélectionnées (titre, auteur, disponibles) sont définies comme NOT NULL dans la table `livre`. Par conséquent, il n'y a pas de risque de rencontrer des valeurs NULL pour ces colonnes, et les variables hôtes peuvent être utilisées directement sans vérification supplémentaire.

## Exercice 5 — Suivre le déroulement d'un curseur

```c
#include <stdio.h>
EXEC SQL INCLUDE sqlca;
int main(void)
{
EXEC SQL BEGIN DECLARE SECTION;
int v_adh = 2;
char v_titre[81];
char v_retour[11];
short i_retour;
EXEC SQL END DECLARE SECTION;
int en_cours = 0;
EXEC SQL WHENEVER SQLERROR STOP;
EXEC SQL CONNECT TO bibliotheque USER etudiant;
EXEC SQL DECLARE c_emp CURSOR FOR
SELECT l.titre, e.date_retour
FROM emprunt e JOIN livre l ON l.id_livre = e.id_livre
WHERE e.id_adherent = :v_adh
ORDER BY e.date_emprunt;
EXEC SQL OPEN c_emp;
EXEC SQL WHENEVER NOT FOUND DO BREAK;
for (;;) {
EXEC SQL FETCH c_emp INTO :v_titre, :v_retour :i_retour;
if (i_retour == -1) {
printf("%s : NON RENDU\n", v_titre);
en_cours++;
} else {
printf("%s : rendu le %s\n", v_titre, v_retour);
}
}
EXEC SQL WHENEVER NOT FOUND CONTINUE;
EXEC SQL CLOSE c_emp;
printf("Emprunts en cours : %d\n", en_cours);
EXEC SQL DISCONNECT;
return 0;
}

```

### 1. Relevez, avec leurs numéros de ligne : les variables hôtes en entrée, les variables hôtes en sortie, la variable indicatrice, et les quatre étapes du curseur.

- Variables hôtes en entrée :
  - Ligne 7 : `int v_adh = 2;` (id de l'adhérent pour lequel on veut récupérer les emprunts)
- Variables hôtes en sortie :
  - Ligne 8 : `char v_titre[81];` (titre du livre emprunté)
  - Ligne 9 : `char v_retour[11];` (date de retour du livre)
- Variable indicatrice :
  - Ligne 10 : `short i_retour;` (indique si la date de retour est NULL ou non)
- Quatre étapes du curseur :
  1. Déclaration du curseur : Ligne 17-21
  2. Ouverture du curseur : Ligne 22
  3. Récupération des lignes (FETCH) : Ligne 24-31
  4. Fermeture du curseur : Ligne 34

### 2. Écrivez exactement ce qu'affiche le programme.

```
Titre du livre 2 : rendu le 2024-05-01
Titre du livre 1 : NON RENDU
Emprunts en cours : 1
```

### 3. Complétez le tableau de déroulement :

| Instruction | sqlca.sqlcode | v_titre          | i_retour     | Affichage                              |
| ----------- | ------------- | ---------------- | ------------ | -------------------------------------- |
| FETCH n° 1  | 0             | Titre du livre 1 | -1           | Titre du livre 1 : NON RENDU           |
| FETCH n° 2  | 0             | Titre du livre 2 | 0            | Titre du livre 2 : rendu le 2024-05-01 |
| FETCH n° 3  | 100           | (non défini)     | (non défini) | (aucun affichage, boucle terminée)     |
| FETCH n° 4  | 100           | (non défini)     | (non défini) | (aucun affichage, boucle terminée)     |

### 4. Que se passe-t-il si on remplace :v_retour :i_retour par :v_retour (sans indicatrice) ? Précisez ce qui est affiché avant l'arrêt

Si on remplace `:v_retour :i_retour` par `:v_retour` (sans indicatrice), le programme ne pourra pas détecter si la valeur de `date_retour` est NULL ou non.

Dans ce cas, lorsque le programme rencontre un emprunt avec une date de retour NULL, il ne pourra pas gérer correctement cette situation. Le comportement sera le suivant :

- Pour le premier emprunt (Titre du livre 1), la date de retour est NULL
  , donc `v_retour` contiendra une valeur indéfinie (probablement une chaîne vide ou des caractères aléatoires). Le programme affichera quelque chose comme :

```
Titre du livre 1 : rendu le (valeur indéfinie)

```

### 5. Qu'affiche le programme si v_adh vaut 4 ?

Si `v_adh` vaut 4, le programme exécutera la requête pour récupérer les emprunts de l'adhérent avec l'ID 4.

- Si l'adhérent 4 n'a aucun emprunt enregistré, le curseur ne
  renverra aucune ligne, et le programme affichera :

```
Emprunts en cours : 0

```

### 6. Un étudiant supprime la ligne 34 (WHENEVER NOT FOUND CONTINUE). Son programme compile-t-il encore ? Expliquez.

Oui, le programme compile encore. La directive `EXEC SQL WHENEVER NOT FOUND CONTINUE;` est utilisée pour définir le comportement du programme lorsqu'une instruction SQL ne trouve pas de ligne correspondante (sqlcode = 100). Si cette ligne est supprimée, le comportement par défaut sera appliqué, qui est de continuer l'exécution du programme sans interruption. Cependant, cela peut entraîner des problèmes si le programme s'attend à ce que la boucle se termine
correctement après avoir atteint la fin des résultats du curseur. Le programme pourrait entrer dans une boucle infinie ou tenter d'accéder à des variables non initialisées, ce qui pourrait provoquer des erreurs d'exécution.

## Exercice 6 — Écrire un programme avec curseur

### 1. Écrivez la requête SQL qui donne, pour chaque adhérent (y compris ceux qui n'ont jamais emprunté), son nom, son prénom, sa ville, son nombre total d'emprunts et son nombre d'emprunts en cours, triés par nom.

```sql
SELECT a.nom, a.prenom, a.ville,
         COUNT(e.id_emprunt) AS total_emprunts,
         SUM(CASE WHEN e.date_retour IS NULL THEN 1 ELSE 0 END) AS emprunts_en_cours
FROM adherent a
LEFT JOIN emprunt e ON a.id_adherent = e.id_adherent
GROUP BY a.id_adherent, a.nom, a.prenom, a.ville
ORDER BY a.nom;
```

### 2. Écrivez le programme bilan.pgc qui parcourt ce résultat avec un curseur et affiche une ligne par adhérent, sous la forme :

```text
Ben Salah Yasmine (Tunis) : 2 emprunt(s), 1 en cours
...
Zouari Lina (ville inconnue) : 0 emprunt(s), 0 en cours
```

```c
#include <stdio.h>
EXEC SQL INCLUDE sqlca;

EXEC SQL BEGIN DECLARE SECTION;
    char v_nom[31];
    char v_prenom[31];
    char v_ville[31];
    int v_total_emprunts;
    int v_emprunts_en_cours;
EXEC SQL END DECLARE SECTION;

EXEC SQL WHENEVER SQLERROR STOP;
int main(void) {

    EXEC SQL CONNECT TO bibliotheque USER etudiant;

    EXEC SQL DECLARE c_bilan CURSOR FOR
        SELECT a.nom, a.prenom, a.ville,
               COUNT(e.id_emprunt) AS total_emprunts,
               SUM(CASE WHEN e.date_retour IS NULL THEN 1 ELSE 0 END) AS emprunts_en_cours
        FROM adherent a
        LEFT JOIN emprunt e ON a.id_adherent = e.id_adherent
        GROUP BY a.id_adherent, a.nom, a.prenom, a.ville
        ORDER BY a.nom;

    EXEC SQL OPEN c_bilan;
    EXEC SQL WHENEVER NOT FOUND DO BREAK;

    for (;;) {
        EXEC SQL FETCH c_bilan INTO :v_nom, :v_prenom, :v_ville, :v_total_emprunts, :v_emprunts_en_cours;
        printf("%s %s (%s) : %d emprunt(s), %d en cours\n", v_nom, v_prenom, v_ville[0] ? v_ville : "ville inconnue", v_total_emprunts, v_emprunts_en_cours);
    }

    EXEC SQL CLOSE c_bilan;
    EXEC SQL DISCONNECT;
    return 0;
}

```

### 3. Donnez l'affichage complet obtenu sur les données de l'énoncé.

```
Ben Salah Yasmine (Tunis) : 2 emprunt(s), 1 en cours
Haddad Omar (Sousse) : 0 emprunt(s), 0 en cours
Mejri Salma (Tunis) : 2 emprunt(s), 1 en cours
Trabelsi Karim (Sfax) : 3 emprunt(s), 2 en cours
Zouari Lina (ville inconnue) : 0 emprunt(s), 0 en cours
```

### 4. Modifiez le programme pour qu'il ne traite que les adhérents d'une ville passée en argument (./bilan Tunis). Qu'affiche ./bilan Tunis ? Lina Zouari peut-elle apparaître avec cette version ? Pourquoi ?

Pour modifier le programme afin qu'il ne traite que les adhérents d'une ville passée en argument, vous pouvez ajouter une condition dans la requête SQL pour filtrer par ville. Voici la version modifiée du programme :

```c
#include <stdio.h>
EXEC SQL INCLUDE sqlca;

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <ville>\n", argv[0]);
        return 1;
    }

    char v_ville[31];
    strcpy(v_ville, argv[1]);

    EXEC SQL CONNECT TO bibliotheque USER etudiant;

    EXEC SQL DECLARE c_bilan CURSOR FOR
        SELECT a.nom, a.prenom, a.ville,
               COUNT(e.id_emprunt) AS total_emprunts,
               SUM(CASE WHEN e.date_retour IS NULL THEN 1 ELSE 0 END) AS emprunts_en_cours
        FROM adherent a
        LEFT JOIN emprunt e ON a.id_adherent = e.id_adherent
        WHERE a.ville = :v_ville
        GROUP BY a.id_adherent, a.nom, a.prenom, a.ville
        ORDER BY a.nom;

    EXEC SQL OPEN c_bilan;
    EXEC SQL WHENEVER NOT FOUND DO BREAK;

    for (;;) {
        EXEC SQL FETCH c_bilan INTO :v_nom, :v_prenom, :v_ville, :v_total_emprunts, :v_emprunts_en_cours;
        printf("%s %s (%s) : %d emprunt(s), %d en cours\n", v_nom, v_prenom, v_ville[0] ? v_ville : "ville inconnue", v_total_emprunts, v_emprunts_en_cours);
    }

    EXEC SQL CLOSE c_bilan;
    EXEC SQL DISCONNECT;
    return 0;
}
```

### Exercice 7 — Transactions : emprunter et rendre un livre

Partie A — Emprunter

Écrivez le programme emprunter.pgc, lancé avec un numéro de livre et un numéro d'adhérent
(./emprunter 6 4), qui respecte les règles suivantes :

- si le livre n'existe pas → afficher « Livre n inexistant » et s'arrêter ;
- s'il ne reste aucun exemplaire (disponibles = 0) → afficher « titre : aucun exemplaire disponible »
  et s'arrêter ;
- sinon : obtenir un numéro d'emprunt avec nextval('seq_emprunt'), insérer l'emprunt (date du
  jour, date de retour NULL), diminuer disponibles de 1, valider, puis afficher « Emprunt n° k
  enregistré : titre (il reste r exemplaire(s)) » ;
- en cas d'erreur SQL (par exemple un adhérent inexistant) → afficher le message d'erreur, annuler
  toute la transaction et afficher « Emprunt annulé ».

### 1. Écrivez le programme.

```c
#include <stdio.h>
#include <stdlib.h>
EXEC SQL INCLUDE sqlca;

int main(int argc, char *argv[]) {
    if (argc != 3) {
        fprintf(stderr, "Usage: %s <id_livre> <id_adherent>\n", argv[0]);
        return 1;
    }

    int v_id_livre = atoi(argv[1]);
    int v_id_adherent = atoi(argv[2]);
    char v_titre[81];
    int v_disponibles;
    int v_emprunt_id;

    EXEC SQL CONNECT TO bibliotheque USER etudiant;

    EXEC SQL WHENEVER SQLERROR GOTO error;

    EXEC SQL SELECT titre, disponibles INTO :v_titre, :v_disponibles
             FROM livre WHERE id_livre = :v_id_livre;

    if (sqlca.sqlcode == 100) {
        printf("Livre %d inexistant\n", v_id_livre);
        EXEC SQL DISCONNECT;
        return 1;
    }

    if (v_disponibles == 0) {
        printf("%s : aucun exemplaire disponible\n", v_titre);
        EXEC SQL DISCONNECT;
        return 1;
    }

    // Obtenir un numéro d'emprunt
    EXEC SQL SELECT nextval('seq_emprunt') INTO :v_emprunt_id;

    // Insérer l'emprunt
    EXEC SQL INSERT INTO emprunt (id_emprunt, id_livre, id_adherent, date_emprunt, date_retour)
             VALUES (:v_emprunt_id, :v_id_livre, :v_id_adherent, CURRENT_DATE, NULL);

    // Diminuer le nombre d'exemplaires disponibles
    EXEC SQL UPDATE livre SET disponibles = disponibles - 1 WHERE id_livre = :v_id_livre;

    // Valider la transaction
    EXEC SQL COMMIT;

    printf("Emprunt n° %d enregistré : %s (il reste %d exemplaire(s))\n", v_emprunt_id, v_titre, v_disponibles - 1);

    EXEC SQL DISCONNECT;
    return 0;

error:
    printf("Erreur SQL : %s\n", sqlca.sqlerrm.sqlerrmc);
    EXEC SQL ROLLBACK;
    printf("Emprunt annulé\n");
    EXEC SQL DISCONNECT;
    return 1;
}
```

### 2. On lance successivement, sur les données initiales : ./emprunter 6 4, ./emprunter 3 4, ./emprunter 6 99, puis ./emprunter 5 4. Donnez l'affichage de chaque appel et l'état de la colonne disponibles des livres 5 et 6 à la fin.

- Pour `./emprunter 6 4` :

```
Emprunt n° 8 enregistré : Bases de données (il reste 3 exemplaire(s))
```

- Pour `./emprunter 3 4` :

```
La Peste : aucun exemplaire disponible
```

- Pour `./emprunter 6 99` :

```
Erreur SQL : relation "adherent" n'existe pas
Emprunt annulé
```

- Pour `./emprunter 5 4` :

```
Emprunt n° 9 enregistré : Notre-Dame de Paris (il reste 1 exemplaire(s))
```

- État final de la colonne `disponibles` :
  - Livre 5 (Notre-Dame de Paris) : 1 exemplaire disponible
  - Livre 6 (Bases de données) : 3 exemplaires disponibles

### 3. Le dernier emprunt n'a pas le numéro 9. Pourquoi ? Est-ce un problème ?

Le dernier emprunt n'a pas le numéro 9 car le numéro d'emprunt est généré par la séquence `seq_emprunt`, qui est incrémentée à chaque appel de `nextval`. Si un emprunt échoue (comme dans le cas de `./emprunter 6 99`), la séquence a quand même été incrémentée, ce qui signifie que le prochain numéro d'emprunt disponible sera supérieur à celui attendu.

### 4. Pourquoi l'INSERT et l'UPDATE doivent-ils faire partie de la même transaction ? Décrivez ce qui pourrait arriver sinon.

L'INSERT et l'UPDATE doivent faire partie de la même transaction pour garantir l'intégrité des données. Si ces deux opérations ne sont pas exécutées dans une transaction unique, il est possible que l'une réussisse tandis que l'autre échoue, ce qui pourrait entraîner un état incohérent dans la base de données.

### 5. Que se passe-t-il si on oublie le COMMIT ? Le programme affiche-t-il une erreur ?

Si on oublie le COMMIT, les modifications apportées par l'INSERT et l'UPDATE ne seront pas enregistrées de manière permanente dans la base de données. Le programme ne génèrera pas d'erreur immédiate, mais les changements effectués seront perdus lorsque la connexion à la base de données sera fermée ou que le programme se terminera. Cela signifie que les emprunts enregistrés et les mises à jour du nombre d'exemplaires disponibles ne seront pas reflétés dans la base de données, ce qui peut entraîner des incohérences et des problèmes pour les utilisateurs ultérieurs.

Partie B — Rendre

Écrivez le programme rendre.pgc, lancé avec un numéro d'emprunt (./rendre 5), qui enregistre le
retour du livre :

- mettre date_retour à la date du jour, seulement si l'emprunt n'est pas déjà rendu ;
- si aucune ligne n'a été modifiée → afficher « Emprunt n introuvable ou déjà rendu » ;
- sinon → augmenter de 1 les exemplaires disponibles du livre concerné, valider et afficher « Retour
  enregistré pour l'emprunt n ».

### 6. Écrivez le programme. Indice : utilisez sqlca.sqlerrd[2].

```c
#include <stdio.h>
EXEC SQL INCLUDE sqlca;

int main(int argc, char *argv[]) {
    if (argc != 2) {
        fprintf(stderr, "Usage: %s <id_emprunt>\n", argv[0]);
        return 1;
    }

    int v_id_emprunt = atoi(argv[1]);
    int v_id_livre;

    EXEC SQL CONNECT TO bibliotheque USER etudiant;

    EXEC SQL WHENEVER SQLERROR GOTO error;

    // Mettre à jour la date de retour si l'emprunt n'est pas déjà rendu
    EXEC SQL UPDATE emprunt
             SET date_retour = CURRENT_DATE
             WHERE id_emprunt = :v_id_emprunt AND date_retour IS NULL;

    if (sqlca.sqlerrd[2] == 0) {
        printf("Emprunt %d introuvable ou déjà rendu\n", v_id_emprunt);
        EXEC SQL DISCONNECT;
        return 1;
    }

    // Récupérer l'id du livre concerné par l'emprunt
    EXEC SQL SELECT id_livre INTO :v_id_livre FROM emprunt WHERE id_emprunt = :v_id_emprunt;

    // Augmenter le nombre d'exemplaires disponibles du livre concerné
    EXEC SQL UPDATE livre SET disponibles = disponibles + 1 WHERE id_livre = :v_id_livre;

    // Valider la transaction
    EXEC SQL COMMIT;

    printf("Retour enregistré pour l'emprunt %d\n", v_id_emprunt);

    EXEC SQL DISCONNECT;
    return 0;
}
```

### 7. Donnez l'affichage de ./rendre 5, ./rendre 3 et ./rendre 50

- Pour `./rendre 5` :

```
Retour enregistré pour l'emprunt 5
```

- Pour `./rendre 3` :

```
Emprunt 3 introuvable ou déjà rendu
```

- Pour `./rendre 50` :

```
Emprunt 50 introuvable ou déjà rendu
```

### Exercice 8 — Réflexion : quand utiliser le SQL embarqué ?

### 1. Citez trois avantages et trois limites du SQL embarqué

**Avantages :**

1. **Intégration directe** : Le SQL embarqué permet d'intégrer directement les requêtes SQL dans le code source du programme, ce qui facilite la gestion des interactions avec la base de données.
2. **Sécurité** : L'utilisation de variables hôtes et de paramètres permet de réduire le risque d'injection SQL, car les valeurs sont passées de manière sécurisée.
3. **Performance** : Les requêtes SQL peuvent être précompilées, ce qui peut améliorer les performances d'exécution par rapport à l'exécution de requêtes SQL dynamiques.

**Limites :**

1. **Complexité de maintenance** : Le SQL embarqué peut rendre le code plus complexe à maintenir, surtout lorsqu'il y a de nombreuses requêtes SQL intégrées.
2. **Portabilité** : Les programmes utilisant le SQL embarqué peuvent être moins portables, car ils dépendent de l'environnement d'exécution et des bibliothèques spécifiques.
3. **Difficulté de débogage** : Le débogage des programmes avec du SQL embarqué peut être plus difficile en raison de la complexité des interactions entre le code C et les requêtes SQL.

### 2. Pour chaque situation, choisissez l'approche la plus adaptée — SQL embarqué, API d'appel (JDBC), procédure / déclencheur stocké (PL/pgSQL) ou ORM — et justifiez en une ou deux phrases :

| a/d | Situation                                                                                                                                      |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| a   | Une banque doit modifier un programme COBOL de calcul des intérêts qui contient déjà des centaines d'instructions EXEC SQL.                    |
| b   | Une jeune entreprise développe une application web en Java pour réserver des salles de réunion.                                                |
| c   | La règle « un adhérent ne peut pas avoir plus de 3 emprunts en cours » doit être respectée, quelle que soit l'application qui modifie la base. |
| d   | Chaque nuit, un programme en C charge 2 millions de lignes dans l'entrepôt de données avec des requêtes toujours identiques.                   |

| a | SQL embarqué : Le programme COBOL existant utilise déjà EXEC SQL, donc il est logique de continuer à utiliser le SQL embarqué pour les modifications. |
| b | API d'appel (JDBC) : Pour une application web en Java, JDBC est la solution la plus adaptée pour interagir avec la base de données de manière sécurisée et efficace. |
| c | Procédure / déclencheur stocké (PL/pgSQL) : La règle de gestion doit être appliquée au niveau de la base de données pour garantir son respect, indépendamment de l'application utilisée. |
| d | SQL embarqué : Pour un programme en C qui exécute des requêtes identiques chaque nuit, le SQL embarqué permet d'optimiser les performances et de simplifier le code en intégrant directement les requêtes dans le programme. |

### 3. Complétez le tableau de correspondance entre le SQL embarqué en C et JDBC en Java :

| Notion                             | SQL embarqué (ECPG) | JDBC                                                |
| ---------------------------------- | ------------------- | --------------------------------------------------- |
| Envoyer une valeur à la requête    | :v_variable         | PreparedStatement.set<Type>(index, value)           |
| Récupérer une valeur de la requête | INTO :v_variable    | ResultSet.get<Type>(index)                          |
| Exécuter une requête               | EXEC SQL <requête>  | PreparedStatement.executeQuery() ou executeUpdate() |
| Lire plusieurs lignes              | EXEC SQL <requête>  | ResultSet.next()                                    |
| Détecter une erreur                | SQLCODE             | SQLException                                        |
| Savoir si une valeur est NULL      | :v_variable IS NULL | ResultSet.wasNull()                                 |
| Valider la transaction             | COMMIT              | Connection.commit()                                 |
