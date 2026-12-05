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





