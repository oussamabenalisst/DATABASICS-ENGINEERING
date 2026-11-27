CREATE TABLE etudiant (
    id_etudiant INT PRIMARY KEY,
    nom VARCHAR(50),
    prenom VARCHAR(50),
    date_naissance DATE,
    filiere VARCHAR(100)
);

CREATE TABLE module (
    code_module  VARCHAR(10) PRIMARY KEY,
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


INSERT INTO etudiant (id_etudiant, nom, prenom, filiere) VALUES
(1, 'Ben Ali', 'Sami', 'GL'),
(2, 'Trabelsi', 'Amel', 'GL'),
(3, 'Gharbi', 'Mehdi', 'GL'),
(4, 'Jlassi', 'Ines', 'GL'),
(5, 'Mansouri', 'Yassine', 'RT'),
(6, 'Khelifi', 'Rania', 'IIA');


INSERT INTO module (code_module, intitule, coefficient, volume_horaire) VALUES
('BD', 'Ingénierie des bases de données', 3, 42),
('POO', 'Programmation orientée objet', 2, 42),
('WEB', 'Développement Web', 2, 42),
('ANG', 'Anglais technique', 1, 21);

INSERT INTO note (id_etudiant, code_module, note) VALUES
(1, 'BD', 14),
(1, 'POO', 12),
(1, 'WEB', 15),
(1, 'ANG', 14),
(2, 'BD', 17),
(2, 'POO', 16),
(2, 'WEB', 18),
(2, 'ANG', 15),
(3, 'BD', 8),
(3, 'POO', 9),
(3, 'WEB', 11),
(3, 'ANG', 10),
(4, 'BD', 12),
(4, 'POO', 10),
(4, 'WEB', 13),
(5, 'BD', 10),
(5, 'POO', 11);