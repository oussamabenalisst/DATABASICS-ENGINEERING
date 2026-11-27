# Résumé du Chapitre 2 : Le SQL Embarqué (Embedded SQL)

**Module :** Ingénierie des bases de données (Licence 2 Business Intelligence)  
**Outils principaux :** Langage C, PostgreSQL et son précompilateur **ECPG** (équivalent Oracle : **Pro*C**).

---

## 1. Qu'est-ce que le SQL embarqué ?

Le **SQL embarqué** consiste à intégrer directement des instructions SQL à l'intérieur du code source d'un programme écrit dans un langage de programmation classique appelé **langage hôte** (C, COBOL, Java...).

* **Syntaxe de base :** En langage C, toute instruction SQL commence par `EXEC SQL` et se termine par un point-virgule `;`.
* **Le défaut d'impédance (Impedance Mismatch) :** C'est l'ensemble des incompatibilités entre le monde SQL (manipule des ensembles de lignes, gère la valeur `NULL`) et le langage C (manipule une variable à la fois, pas de `NULL` natif). Le SQL embarqué résout ce problème grâce aux **variables hôtes**, aux **variables indicatrices** et aux **curseurs**.

### Comparaison avec les autres méthodes d'accès aux données
| Approche | Principe | Vérification du SQL | Exemples |
| :--- | :--- | :--- | :--- |
| **SQL embarqué** | SQL écrit directement dans le code (`EXEC SQL`) | À la **précompilation** (avant l'exécution) | ECPG (C), Pro*C, SQLJ |
| **API d'appel** | Requête passée sous forme de chaîne de caractères | À l'**exécution** uniquement | JDBC (Java), ODBC, libpq |
| **Logique stockée** | Code exécuté directement sur le serveur SGBD | À la création de la fonction/procédure | PL/pgSQL, PL/SQL |
| **ORM** | Manipulation d'objets, le SQL est généré automatiquement | À l'exécution | Hibernate, SQLAlchemy |

---

## 2. Chaîne de précompilation et de compilation

Un compilateur C standard (`gcc`) ne comprend pas les instructions `EXEC SQL`. Il faut donc une étape supplémentaire avant la compilation : la **précompilation**.

$$\text{fichier.pgc} \xrightarrow{\text{1. ecpg}} \text{fichier.c} \xrightarrow{\text{2. gcc -c}} \text{fichier.o} \xrightarrow{\text{3. gcc -lecpg}} \text{exécutable} \xrightarrow{\text{4. ./exécutable}} \text{Exécution}$$

1. **Précompilation (`ecpg`) :** Vérifie la syntaxe SQL et les variables hôtes, puis traduit les lignes `EXEC SQL` en appels de fonctions C pur. *(Note : `ecpg` ne vérifie pas si les tables existent réellement en base, contrairement à Pro*C avec `sqlcheck=semantics`).*
2. **Compilation (`gcc -c`) :** Compile le code C généré en fichier objet (`.o`).
3. **Édition de liens (`gcc -lecpg`) :** Lie le code objet avec la bibliothèque `libecpg` qui assure la communication avec PostgreSQL.
4. **Exécution :** Lancement du programme.

### SQL Statique vs SQL Dynamique
* **SQL Statique :** La structure de la requête est connue à l'écriture du code (seules les valeurs changent via les variables hôtes). Sécurisé contre les injections SQL.
* **SQL Dynamique :** La requête est construite dynamiquement pendant l'exécution (`PREPARE` et `EXECUTE` avec `USING`).

---

## 3. Les Variables Hôtes et les Valeurs NULL

Les **variables hôtes** permettent d'échanger des données entre le programme C (entrée) et le SGBD (sortie).

### Règles d'utilisation
1. **Déclaration obligatoire** dans une section dédiée :
   ```c
   EXEC SQL BEGIN DECLARE SECTION;
   int v_id;
   char v_nom[51]; // Toujours prévoir n + 1 cases pour le caractère '\0'
   double v_note;
   short i_note;   // Variable indicatrice
   EXEC SQL END DECLARE SECTION;
   ```
2. **Règle des deux-points (`:`) :** On préfixe la variable par `:` dans une instruction `EXEC SQL` (ex: `:v_id`), mais **jamais** dans le code C classique (ex: `printf("%d", v_id)`).
3. Une variable hôte remplace uniquement une **valeur**, jamais un nom de table ou de colonne.

### Gestion des valeurs `NULL` : La variable indicatrice
Puisqu'un `int` ou un `double` en C ne peut pas stocker `NULL`, on associe une variable de type `short` juste après la variable hôte (**sans virgule entre les deux** : `:v_moy :i_moy`).

* `i_moy == 0` : La valeur a été lue normalement.
* `i_moy == -1` : La valeur est **`NULL`** (le contenu de `v_moy` est invalide). Pour insérer un `NULL` en base, on affecte `-1` à l'indicatrice avant l'`INSERT` ou l'`UPDATE`.
* `i_moy > 0` : La chaîne de caractères a été tronquée (variable C trop petite).

---

## 4. Gestion des erreurs : SQLCA et WHENEVER

### La structure `SQLCA` (SQL Communication Area)
Incluse via `EXEC SQL INCLUDE sqlca;`, elle fournit un compte rendu après chaque instruction SQL :
* `sqlca.sqlcode` :
  * `0` : Succès.
  * `100` : Aucune ligne trouvée (`NOT FOUND`) ou fin d'un curseur.
  * `< 0` : Erreur SQL.
* `sqlca.sqlerrm.sqlerrmc` : Texte détaillé du message d'erreur.
* `sqlca.sqlerrd[2]` : Nombre de lignes affectées par la dernière instruction (`INSERT`, `UPDATE`, `DELETE`).

### La directive `WHENEVER` (Gestion automatique)
Permet d'automatiser le contrôle d'erreur sans écrire de `if` après chaque requête :
```c
EXEC SQL WHENEVER <condition> <action>;
```
* **Conditions :** `SQLERROR` (`sqlcode < 0`), `NOT FOUND` (`sqlcode == 100`), `SQLWARNING`.
* **Actions :** `GOTO etiquette`, `DO BREAK`, `CONTINUE`, `STOP`, `SQLPRINT`, `DO fonction()`.

> **⚠️ Pièges importants avec `WHENEVER` :**
> 1. Sa portée est **lexicale** (elle suit l'ordre des lignes dans le fichier source, pas l'ordre d'exécution). Il faut désactiver un `DO BREAK` après une boucle avec `EXEC SQL WHENEVER NOT FOUND CONTINUE;`.
> 2. Au début d'un bloc `erreur:`, il faut toujours écrire `EXEC SQL WHENEVER SQLERROR CONTINUE;` pour éviter une boucle infinie si le `ROLLBACK` échoue à son tour.

---

## 5. Les Curseurs (Lecture multi-lignes)

Un `SELECT ... INTO` ne fonctionne que si la requête renvoie **exactement une ligne**. Si elle renvoie plusieurs lignes, il faut utiliser un **curseur** en 4 étapes :

1. **Déclarer (`DECLARE`) :** Associe un nom à la requête (ne l'exécute pas encore).
   ```c
   EXEC SQL DECLARE c_etu CURSOR FOR SELECT nom FROM etudiant WHERE filiere = :v_filiere;
   ```
2. **Ouvrir (`OPEN`) :** Exécute la requête avec la valeur actuelle des variables hôtes.
   ```c
   EXEC SQL OPEN c_etu;
   ```
3. **Lire (`FETCH`) :** Récupère les lignes une par une dans une boucle jusqu'à `sqlcode == 100`.
   ```c
   EXEC SQL WHENEVER NOT FOUND DO BREAK;
   for (;;) {
       EXEC SQL FETCH c_etu INTO :v_nom;
       printf("%s\n", v_nom);
   }
   EXEC SQL WHENEVER NOT FOUND CONTINUE;
   ```
4. **Fermer (`CLOSE`) :** Libère les ressources du curseur.
   ```c
   EXEC SQL CLOSE c_etu;
   ```

---

## 6. Les Transactions

Contrairement à l'invite de commande `psql`, **il n'y a pas d'autocommit par défaut avec ECPG** :
* La première instruction SQL démarre automatiquement une transaction.
* Si le programme se termine ou se déconnecte (`EXEC SQL DISCONNECT;`) sans validation, **toutes les modifications sont annulées**.

### Instructions transactionnelles
* `EXEC SQL COMMIT;` : Valide définitivement toutes les modifications de la transaction.
* `EXEC SQL ROLLBACK;` : Annule toutes les modifications depuis le début de la transaction (modèle **"tout ou rien"**).
* `EXEC SQL SAVEPOINT nom_point;` et `EXEC SQL ROLLBACK TO SAVEPOINT nom_point;` : Permet d'annuler uniquement une partie de la transaction.

---

## 7. Intérêt en Informatique Décisionnelle (BI)

Bien que moins utilisé pour le développement web moderne, le SQL embarqué reste crucial en BI pour :
1. **Comprendre les systèmes sources (Legacy) :** De nombreuses banques, assurances et administrations utilisent encore des programmes COBOL ou C avec SQL embarqué qui alimentent les entrepôts de données (Data Warehouses).
2. **Traitements ETL critiques :** Certains chargements massifs de données utilisent `Pro*C` pour ses performances élevées (requêtes pré-optimisées).
3. **Maîtrise des concepts universels :** La gestion des curseurs, des variables liées (bind variables), des indicateurs `NULL` et des transactions se retrouve à l'identique dans JDBC, ODBC, Talend, SSIS ou Python (`psycopg`).