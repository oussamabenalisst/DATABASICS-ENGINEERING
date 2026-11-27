# PostgreSQL PL/pgSQL — Explication en français

Ce document explique le fichier `PostgreSQL.session.sql` et les concepts de PL/pgSQL (Procedural Language/PostgreSQL), l'extension procédurale de PostgreSQL à SQL.

---

## 1. Qu'est-ce que PL/pgSQL ?

PL/pgSQL est le langage procédural natif de PostgreSQL. Il permet d'écrire du code impératif (variables, boucles, conditions, sous-programmes) autour du SQL, et s'exécute côté serveur.

Contrairement à Oracle PL/SQL, PL/pgSQL est le langage par défaut pour les fonctions et procédures stockées dans PostgreSQL.

---

## 2. Structure d'une fonction / procédure stockée

Une fonction ou procédure stockée en PL/pgSQL utilise généralement le format suivant :

```sql
CREATE OR REPLACE PROCEDURE nom_procedure(
    param1 TYPE,
    param2 TYPE
) LANGUAGE plpgsql AS $$
DECLARE
    -- déclarations de variables
BEGIN
    -- instructions exécutables
EXCEPTION
    -- gestion des erreurs
END;
$$
```

- `LANGUAGE plpgsql` : indique que le corps est écrit en PL/pgSQL.
- `$$ ... $$` : délimiteur de chaîne (dollar-quoting) pour éviter d'échapper les guillemets simples.
- `DECLARE` : section optionnelle pour les variables.
- `BEGIN ... END` : corps exécutable.
- `EXCEPTION` : gestion des erreurs (optionnelle).

---

## 3. Analyse de `PostgreSQL.session.sql`

Le fichier contient une procédure `maj_note` qui met à jour une note dans la table `note` :

```sql
CREATE OR REPLACE PROCEDURE maj_note(
        p_id INTEGER,
        p_code VARCHAR,
        p_note NUMERIC
    ) LANGUAGE plpgsql AS $$
DECLARE v_old NUMERIC;
BEGIN
SELECT note INTO STRICT v_old
FROM note
WHERE id_etudiant = p_id
    AND code_module = p_code;
UPDATE note
SET note = p_note
WHERE id_etudiant = p_id
    AND code_module = p_code;
RAISE NOTICE 'Ancienne note : % -> %',
COALESCE(v_old, 0),
p_note;
-- pas de COMMIT : interdit dans un bloc ayant une clause EXCEPTION
EXCEPTION
WHEN no_data_found THEN RAISE EXCEPTION 'Note introuvable' USING ERRCODE = 'P0002';
END;
$$
```

### Explication ligne par ligne

| Ligne | Élément | Signification |
|-------|---------|---------------|
| 1-5 | `CREATE OR REPLACE PROCEDURE` | Crée ou remplace la procédure `maj_note` avec 3 paramètres d'entrée. `LANGUAGE plpgsql` spécifie le langage. `$$` ouvre le corps du code. |
| 6 | `DECLARE v_old NUMERIC;` | Déclare une variable `v_old` de type NUMERIC pour stocker l'ancienne note. |
| 7 | `BEGIN` | Début du corps exécutable. |
| 8-11 | `SELECT note INTO STRICT v_old` | Lit l'ancienne note dans `v_old`. `INTO STRICT` lève une erreur si 0 ou plusieurs lignes sont retournées. |
| 12-15 | `UPDATE note SET note = p_note` | Met à jour la note avec la nouvelle valeur. |
| 16-18 | `RAISE NOTICE` | Affiche un message d'information (ancienne note → nouvelle note). `COALESCE(v_old, 0)` gère le cas NULL. |
| 20-21 | `EXCEPTION ... WHEN no_data_found` | Si aucune ligne ne correspond, lève une exception personnalisée avec le code SQLSTATE `P0002`. |
| 22 | `END; $$` | Ferme la procédure et le délimiteur. |

### Points importants

1. **Pas de `COMMIT`** : La procédure ne contient pas de `COMMIT`. Dans PostgreSQL, une procédure appelée dans un bloc avec une clause `EXCEPTION` ne peut pas contenir de `COMMIT` (la transaction est gérée par l'appelant).

2. **`INTO STRICT`** : Garantit que la requête retourne exactement une ligne. Sinon, une exception est levée automatiquement.

3. **`RAISE NOTICE`** : Équivalent de `DBMS_OUTPUT.PUT_LINE` dans Oracle, mais affiche directement dans la console du client SQL.

4. **`RAISE EXCEPTION ... USING ERRCODE`** : Lève une exception avec un code SQLSTATE standard (`P0002` = no data found).

---

## 4. Différences principales Oracle PL/SQL vs PostgreSQL PL/pgSQL

| Concept | Oracle PL/SQL | PostgreSQL PL/pgSQL |
|---------|---------------|---------------------|
| Délimiteur de bloc | `BEGIN ... END;` | `BEGIN ... END;` (dans `$$ ... $$`) |
| Affichage | `DBMS_OUTPUT.PUT_LINE` | `RAISE NOTICE` |
| Exception "aucune donnée" | `NO_DATA_FOUND` | `no_data_found` (minuscules) |
| Lever une exception | `RAISE_APPLICATION_ERROR(-20001, 'msg')` | `RAISE EXCEPTION 'msg' USING ERRCODE = 'XXXX'` |
| Sélecteur INTO | `SELECT ... INTO var` | `SELECT ... INTO STRICT var` (recommandé) |
| Transaction dans procédure | Déconseillé (laisser l'appelant gérer) | Interdit si le bloc a une clause `EXCEPTION` |
| Langage | `LANGUAGE plsql` (implicite) | `LANGUAGE plpgsql` (explicite) |

---

## 5. Types de données courants PL/pgSQL

- `INTEGER` / `INT` : nombres entiers
- `NUMERIC` / `DECIMAL` : nombres décimaux exacts
- `VARCHAR(n)` / `TEXT` : chaînes de caractères
- `BOOLEAN` : vrai/faux
- `DATE` / `TIMESTAMP` : dates et heures
- `%TYPE` : disponible pour déduire le type d'une colonne (ex: `note.note%TYPE`)

---

## 6. Exemple d'appel de la procédure

```sql
CALL maj_note(1, 'BD', 15.5);
```

Ou depuis un bloc anonyme :

```sql
DO $$
BEGIN
    CALL maj_note(1, 'BD', 15.5);
END $$;
```
