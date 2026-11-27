# PostgreSQL PL/pgSQL — Explication détaillée en français

Ce document explique le fichier `PostgreSQL.session.sql` et présente en détail le langage PL/pgSQL (Procedural Language/PostgreSQL), l'extension procédurale de PostgreSQL à SQL, avec une comparaison contre Oracle PL/SQL.

---

## 1. Qu'est-ce que PL/pgSQL ?

PL/pgSQL est le langage procédural natif de PostgreSQL. Il permet d'écrire du code impératif (variables, boucles, conditions, sous-programmes, gestion d'erreurs) autour des instructions SQL, et s'exécute entièrement côté serveur.

Contrairement à Oracle où PL/SQL est une extension optionnelle, **PL/pgSQL est installé par défaut** avec PostgreSQL et est le langage standard pour écrire des fonctions, procédures et triggers stockés.

### Caractéristiques principales

- **Exécution côté serveur** : réduit les allers-retours entre l'application et la base de données.
- **Intégration étroite avec SQL** : les requêtes SQL peuvent être écrites directement dans le code PL/pgSQL.
- **Variables hôtes et types SQL** : utilisation des types de données PostgreSQL natifs (`INTEGER`, `NUMERIC`, `VARCHAR`, `TIMESTAMP`, etc.).
- **Gestion d'erreurs** : bloc `EXCEPTION` similaire à Oracle mais avec les codes SQLSTATE standard.
- **Blocs anonymes** : utilisables avec `DO $$ ... $$;` pour du code sans création d'objet stocké.

---

## 2. Syntaxe et structure d'un bloc PL/pgSQL

### 2.1 Procédure stockée

```sql
CREATE OR REPLACE PROCEDURE nom_procedure(
    param1 TYPE,
    param2 TYPE
) LANGUAGE plpgsql AS $$
DECLARE
    -- déclaration des variables locales
    ma_variable INTEGER := 0;
BEGIN
    -- corps exécutable
    SELECT count(*) INTO ma_variable FROM matable;
EXCEPTION
    WHEN no_data_found THEN
        RAISE NOTICE 'Aucune donnée trouvée';
END;
$$
```

### 2.2 Fonction stockée

Une fonction retourne une valeur et doit obligatoirement inclure une clause `RETURN`.

```sql
CREATE OR REPLACE FUNCTION calculer_total(p_id INTEGER)
RETURNS NUMERIC
LANGUAGE plpgsql AS $$
DECLARE
    v_total NUMERIC;
BEGIN
    SELECT sum(montant) INTO v_total
    FROM factures
    WHERE client_id = p_id;
    
    RETURN COALESCE(v_total, 0);
END;
$$
```

### 2.3 Bloc anonyme (`DO`)

Un bloc anonyme n'est pas stocké dans la base, il s'exécute directement.

```sql
DO $$
DECLARE
    v_nom VARCHAR(50);
BEGIN
    SELECT nom INTO v_nom FROM utilisateurs WHERE id = 1;
    RAISE NOTICE 'Utilisateur : %', v_nom;
EXCEPTION
    WHEN no_data_found THEN
        RAISE NOTICE 'Aucun utilisateur trouvé';
END $$;
```

### 2.4 Éléments du langage

| Élément | Rôle |
|---------|------|
| `LANGUAGE plpgsql` | Indique que le corps est écrit en PL/pgSQL. |
| `$$ ... $$` | Délimiteur de chaîne (dollar-quoting). Permet d'éviter d'échapper les guillemets simples (`'`). |
| `DECLARE` | Section optionnelle pour déclarer variables, curseurs, types. |
| `BEGIN ... END` | Bloc exécutable obligatoire. |
| `EXCEPTION` | Section optionnelle pour gérer les erreurs d'exécution. |
| `RAISE NOTICE` | Affiche un message d'information (équivalent de `DBMS_OUTPUT.PUT_LINE`). |
| `RAISE EXCEPTION` | Lève une erreur qui interrompt l'exécution. |
| `INTO` | Récupère le résultat d'un `SELECT` dans une variable. |
| `COALESCE(val, def)` | Remplace `NULL` par une valeur par défaut. |

---

## 3. Analyse détaillée de `PostgreSQL.session.sql`

Le fichier contient une procédure `maj_note` qui met à jour une note dans la table `note` et gère les erreurs :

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

| Ligne | Élément | Signification détaillée |
|-------|---------|------------------------|
| 1-5 | `CREATE OR REPLACE PROCEDURE maj_note(...)` | Crée (ou remplace) une procédure nommée `maj_note` avec trois paramètres d'entrée : `p_id`, `p_code`, `p_note`. `LANGUAGE plpgsql` précise le langage du corps. `$$` ouvre le corps du code. |
| 6 | `DECLARE v_old NUMERIC;` | Déclare une variable locale `v_old` de type `NUMERIC` destinée à stocker l'ancienne note avant modification. |
| 7 | `BEGIN` | Marque le début de la section exécutable du bloc. |
| 8-11 | `SELECT note INTO STRICT v_old` | Récupère la valeur actuelle de la colonne `note` dans la variable `v_old`. `INTO STRICT` impose qu'**exactement une ligne** soit retournée : sinon une exception est levée automatiquement (`no_data_found` si 0 ligne, `too_many_rows` si plusieurs). |
| 12-15 | `UPDATE note SET note = p_note` | Modifie la valeur de la note pour l'étudiant et le module spécifiés avec la nouvelle valeur passée en paramètre. |
| 16-18 | `RAISE NOTICE` | Affiche un message d'information contenant l'ancienne et la nouvelle note. `COALESCE(v_old, 0)` remplace `NULL` par `0` si l'ancienne note était nulle. Les symboles `%` sont des marqueurs de substitution. |
| 20-21 | `EXCEPTION ... WHEN no_data_found` | Si la requête `SELECT` ne retourne aucune ligne, l'exception `no_data_found` est levée. Le code lève alors une exception personnalisée avec le message `'Note introuvable'` et le code SQLSTATE `P0002`. |
| 22 | `END; $$` | Ferme le bloc exécutable et le délimiteur de chaîne. |

### Points importants à retenir

1. **`INTO STRICT`** : Contrairement à `INTO` simple, `STRICT` garantit qu'une seule et unique ligne est retournée. C'est une sécurité contre les erreurs de données multiples ou absentes.

2. **Absence de `COMMIT`** : La procédure ne contient pas de `COMMIT`. En PostgreSQL, une procédure ou fonction ne doit pas gérer elle-même la transaction quand elle est appelée dans un contexte avec `EXCEPTION`. La transaction est gérée par l'application appelante ou le bloc appelant.

3. **`RAISE NOTICE` vs `DBMS_OUTPUT`** : `RAISE NOTICE` affiche directement le message dans la console du client SQL (psql, pgAdmin, etc.) sans nécessiter d'activation préalable, contrairement à `DBMS_OUTPUT.PUT_LINE` sous Oracle qui demande `SET SERVEROUTPUT ON`.

4. **`RAISE EXCEPTION ... USING ERRCODE`** : Permet de lever une erreur avec un code SQLSTATE standard. `P0002` correspond à "no data found". Les codes SQLSTATE sont standardisés (ISO/ANSI) contrairement aux codes propriétaires d'Oracle (`-20001`, etc.).

---

## 4. Comparaison détaillée : Oracle PL/SQL vs PostgreSQL PL/pgSQL

| Concept | Oracle PL/SQL | PostgreSQL PL/pgSQL |
|---------|---------------|---------------------|
| **Langage par défaut** | Extension optionnelle | Installé et activé par défaut |
| **Déclaration du langage** | Implicite (pas de clause `LANGUAGE`) | `LANGUAGE plpgsql` obligatoire |
| **Délimiteur de code** | `BEGIN ... END;` | `BEGIN ... END;` contenu dans `$$ ... $$` |
| **Bloc anonyme** | `DECLARE ... BEGIN ... END;` | `DO $$ DECLARE ... BEGIN ... END $$;` |
| **Affichage console** | `DBMS_OUTPUT.PUT_LINE` (nécessite `SET SERVEROUTPUT ON`) | `RAISE NOTICE` (affichage direct) |
| **Variable liée à une colonne** | `nom_colonne%TYPE` | `nom_table.nom_colonne%TYPE` (disponible) |
| **Ligne entière d'une table** | `table%ROWTYPE` | `table%ROWTYPE` (disponible) |
| **Select vers variable** | `SELECT ... INTO var` | `SELECT ... INTO STRICT var` (recommandé) |
| **Exception "aucune donnée"** | `NO_DATA_FOUND` | `no_data_found` (minuscules, SQLSTATE `P0002`) |
| **Exception "trop de lignes"** | `TOO_MANY_ROWS` | `too_many_rows` (SQLSTATE `21000`) |
| **Lever une exception métier** | `RAISE_APPLICATION_ERROR(-20001, 'msg')` | `RAISE EXCEPTION 'msg' USING ERRCODE = 'XXXX'` |
| **Exception générique** | `WHEN OTHERS THEN` | `WHEN OTHERS THEN` |
| **Code d'erreur** | `SQLCODE` / `SQLERRM` | `SQLSTATE` / `SQLERRM` (via `GET STACKED DIAGNOSTICS`) |
| **Transaction dans procédure** | `COMMIT` / `ROLLBACK` autorisés | `COMMIT` interdit dans un bloc avec `EXCEPTION` ; géré par l'appelant |
| **Curseur explicite** | `OPEN / FETCH / CLOSE` manuel | Curseurs implicites avec `FOR rec IN (SELECT ...) LOOP` ou explicites |
| **Paramètres de procédure** | `IN`, `OUT`, `IN OUT` | `IN`, `OUT`, `INOUT`, `VARIADIC` |
| **Valeur de retour fonction** | `RETURN valeur` | `RETURN valeur` ou `RETURN NEXT` / `RETURN QUERY` pour les ensembles |
| **Trigger** | `BEFORE/AFTER/INSTEAD OF`, `FOR EACH ROW` | `BEFORE/AFTER/INSTEAD OF`, `FOR EACH ROW` / `FOR EACH STATEMENT` |
| **Variable spéciale trigger** | `:OLD`, `:NEW` | `OLD`, `NEW` (sans deux-points) |
| **Package** | `PACKAGE` / `PACKAGE BODY` (regroupement) | Pas de packages natifs (utiliser des schémas ou extensions) |
| **Fonction dans SQL** | Autorisée si pas de DML | Autorisée si `VOLATILE`/`STABLE`/`IMMUTABLE` déclaré correctement |
| **Surcharge de fonctions** | Supportée | Supportée |
| **Paramètres par défaut** | Supportés | Supportés |
| **Récursivité** | Supportée | Supportée |

---

## 5. Types de données courants PL/pgSQL

| Type PostgreSQL | Usage | Équivalent Oracle |
|-----------------|-------|-------------------|
| `INTEGER` / `INT` | Nombres entiers | `NUMBER` |
| `BIGINT` | Grands entiers | `NUMBER` |
| `NUMERIC` / `DECIMAL` | Décimaux exacts (financier) | `NUMBER(p, s)` |
| `REAL` / `DOUBLE PRECISION` | Décimaux approximatifs | `BINARY_FLOAT` / `BINARY_DOUBLE` |
| `VARCHAR(n)` | Chaînes de caractères limitées | `VARCHAR2(n)` |
| `TEXT` | Chaînes de caractères illimitées | `CLOB` |
| `BOOLEAN` | Vrai/Faux | Pas d'équivalent natif (`NUMBER(1)`) |
| `DATE` | Date (année, mois, jour) | `DATE` |
| `TIMESTAMP` | Date et heure avec précision | `TIMESTAMP` |
| `TIMESTAMPTZ` | Date et heure avec fuseau horaire | `TIMESTAMP WITH TIME ZONE` |
| `%TYPE` | Déduit le type d'une colonne | `colonne%TYPE` |
| `%ROWTYPE` | Déduit la structure d'une ligne | `table%ROWTYPE` |

---

## 6. Exemples pratiques supplémentaires

### 6.1 Boucle sur un curseur implicite

```sql
FOR rec IN SELECT id, nom FROM etudiants WHERE filiere = 'GL' LOOP
    RAISE NOTICE 'Étudiant : % (%)', rec.nom, rec.id;
END LOOP;
```

### 6.2 Condition IF / ELSIF

```sql
IF v_note >= 16 THEN
    RAISE NOTICE 'Très bien';
ELSIF v_note >= 12 THEN
    RAISE NOTICE 'Bien';
ELSIF v_note >= 10 THEN
    RAISE NOTICE 'Passable';
ELSE
    RAISE NOTICE 'Ajourné';
END IF;
```

### 6.3 Gestion d'erreur avec diagnostics

```sql
EXCEPTION
    WHEN no_data_found THEN
        RAISE EXCEPTION 'Aucun enregistrement trouvé (SQLSTATE: %)', SQLSTATE;
    WHEN OTHERS THEN
        RAISE EXCEPTION 'Erreur : %', SQLERRM;
```

---

## 7. Appel de la procédure `maj_note`

```sql
-- Appel direct
CALL maj_note(1, 'BD', 15.5);

-- Depuis un bloc anonyme
DO $$
BEGIN
    CALL maj_note(1, 'BD', 15.5);
EXCEPTION
    WHEN OTHERS THEN
        RAISE NOTICE 'Erreur : %', SQLERRM;
END $$;
```

---

## 8. Bonnes pratiques PL/pgSQL

1. Utiliser `INTO STRICT` pour les `SELECT` qui doivent retourner une seule ligne.
2. Privilégier `RAISE NOTICE` pour le débogage et `RAISE EXCEPTION` pour les erreurs bloquantes.
3. Ne pas placer de `COMMIT` à l'intérieur d'une procédure (laisser l'appelant gérer la transaction).
4. Utiliser `COALESCE` pour gérer les valeurs `NULL` de manière explicite.
5. Préférer les curseurs implicites (`FOR rec IN ... LOOP`) pour la simplicité, sauf besoin de contrôle fin (`OPEN/FETCH/CLOSE`).
6. Déclarer les fonctions comme `IMMUTABLE`, `STABLE` ou `VOLATILE` selon leur comportement pour aider l'optimiseur.
7. Utiliser `%TYPE` et `%ROWTYPE` pour lier les variables aux définitions de tables (maintenance facilitée).
