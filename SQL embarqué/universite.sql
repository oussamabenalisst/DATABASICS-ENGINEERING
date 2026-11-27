CREATE TABLE etudiant (
    id_etudiant INT PRIMARY KEY,
    nom VARCHAR(50),
    prenom VARCHAR(50),
    date_naissance DATE,
    filiere VARCHAR(100)
);

CREATE TABLE module (
    code_module  INT PRIMARY KEY,
    intitule VARCHAR(100),
    coefficient INT ,
    volume_horaire INT
);

CREATE TABLE note (
    id_etudiant INT,
    code_module INT,
    note DECIMAL(5,2) check (note >= 0 and note <= 20),
    PRIMARY KEY (id_etudiant, code_module),
    FOREIGN KEY (id_etudiant) REFERENCES etudiant(id_etudiant),
    FOREIGN KEY (code_module) REFERENCES module(code_module)
)