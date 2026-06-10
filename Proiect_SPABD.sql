drop table if exists Participanti;
drop table if exists Concursuri;
drop table if exists Premii;
drop table if exists Inscrieri;
drop table if exists Trimiteri_Raspunsuri;
drop table if exists Clasament;
drop table if exists Istoric_Concurs;

create table Concursuri(
Concurs_id int auto_increment primary key,
Obiectiv_Concurs varchar(50),
Locatie_Concurs varchar(20),
An_Desfasurare_Concurs int,
Status_Concurs varchar(10)
);

create table Participanti(
id_Participant int primary key,
Concurs_id int,
nume varchar(20),
prenume varchar(20),
email varchar(50),
nr_telefon varchar(10),
FOREIGN KEY(Concurs_id) REFERENCES Concursuri(Concurs_id)
);

create table Inscrieri(
id_Inscriere int auto_increment primary key,
id_Participant int UNIQUE,
data_inscriere date,
FOREIGN KEY(id_Participant) REFERENCES Participanti(id_Participant)
);

create table Trimiteri_Raspunsuri(
id_Trimitere int auto_increment primary key,
data_Trimitere date,
id_Participant int,
id_Inscriere int,
FOREIGN KEY(id_Participant) REFERENCES Participanti(id_Participant),
FOREIGN KEY(id_Inscriere) REFERENCES Inscrieri(id_Inscriere)
);

create table Clasament(
id_Scor int auto_increment primary key,
id_Participant int UNIQUE,
id_Inscriere int UNIQUE,
punctaj_total_obtinut int,
FOREIGN KEY(id_Participant) REFERENCES Participanti(id_Participant),
FOREIGN KEY(id_Inscriere) REFERENCES Inscrieri(id_Inscriere)
);

create table Premii(
Premiu_id int auto_increment primary key,
Premiu varchar(50),
Punctaj_minim_obligatoriu_premiu int,
Concurs_id int,
id_Participant int UNIQUE,
id_Scor int UNIQUE,
FOREIGN KEY(Concurs_id) REFERENCES Concursuri(Concurs_id),
FOREIGN KEY(id_Participant) REFERENCES Participanti(id_Participant),
FOREIGN KEY(id_Scor) REFERENCES Clasament(id_Scor)
);

create table Istoric_Concurs(
id_notificare int auto_increment primary key,
Concurs_id int,
id_Participant int,
Notificare varchar(100),
FOREIGN KEY(Concurs_id) REFERENCES Concursuri(Concurs_id),
FOREIGN KEY(id_Participant) REFERENCES Participanti(id_Participant)
);

INSERT INTO Concursuri(Obiectiv_Concurs, Locatie_Concurs, An_Desfasurare_Concurs, Status_Concurs) VALUES
('Rezolvare probleme de matematica', 'Bucuresti', 2023, 'Inactiv'),	
('Rezolvare probleme de matematica', 'Bucuresti', 2024, 'Inactiv'),
('Rezolvare probleme de matematica', 'Bucuresti', 2025, 'Inactiv'),
('Rezolvare probleme de matematica', 'Bucuresti', 2026, 'Activ');

INSERT INTO Premii(Premiu, Punctaj_minim_obligatoriu_premiu, Concurs_id) VALUES
('Masa de ping - pong + palete', 100, 4),
('Bicicleta', 50, 4),
('Minge de basket', 25, 4);

DROP TRIGGER IF EXISTS Inainte_Stergere_Inscriere;

DELIMITER //

CREATE TRIGGER Inainte_Stergere_Inscriere
BEFORE DELETE ON Inscrieri
FOR EACH ROW
BEGIN
    UPDATE Premii 
    SET id_Participant = NULL, id_Scor = NULL 
    WHERE id_Participant = OLD.id_Participant;

    DELETE FROM Clasament WHERE id_Inscriere = OLD.id_Inscriere;
    
    INSERT INTO Istoric_Concurs(Concurs_id, id_Participant, Notificare)
    SELECT Concurs_id, OLD.id_Participant, 'Inscrierea, scorul si premiile asociate au fost sterse.'
    FROM Participanti WHERE id_Participant = OLD.id_Participant;
END //

DELIMITER ;

DELIMITER //

DROP PROCEDURE IF EXISTS Inscrie_Participant //

CREATE PROCEDURE Inscrie_Participant(
    IN p_id_Participant INT,
    IN p_data_inscriere DATE
)
BEGIN
    DECLARE v_Concurs_id INT;
    DECLARE v_NumeParticipant VARCHAR(50);
    DECLARE v_PrenumeParticipant VARCHAR(50);
    DECLARE v_MesajNotificare VARCHAR(100);
    DECLARE v_NouIdInscriere INT;

    IF EXISTS (SELECT 1 FROM Inscrieri WHERE id_Participant = p_id_Participant) THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Eroare: Acest participant este deja inscris la concurs.';
    
    ELSE
        
        SELECT Concurs_id, nume, prenume 
        INTO v_Concurs_id, v_NumeParticipant, v_PrenumeParticipant
        FROM Participanti 
        WHERE id_Participant = p_id_Participant;

        IF v_Concurs_id IS NOT NULL THEN
            
            INSERT INTO Inscrieri(id_Participant, data_inscriere)
            VALUES (p_id_Participant, p_data_inscriere);
            
            SET v_NouIdInscriere = LAST_INSERT_ID();
            
            INSERT INTO Clasament(id_Participant, id_Inscriere, punctaj_total_obtinut)
            VALUES (p_id_Participant, v_NouIdInscriere, 0);
            
            SET v_MesajNotificare = CONCAT('Participantul ', v_NumeParticipant, ' ', v_PrenumeParticipant, ' s-a inscris si a fost adaugat in clasament.');
            
            INSERT INTO Istoric_Concurs(Concurs_id, id_Participant, Notificare)
            VALUES (v_Concurs_id, p_id_Participant, v_MesajNotificare);
            
            SELECT 'Inscriere realizata. Adaugat in Clasament si Istoric!' AS Status_Operatiune;
            
        ELSE
            SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Eroare: ID-ul participantului nu exista in tabelul Participanti.';
        END IF;
        
    END IF;
END //

DELIMITER ;

DROP PROCEDURE IF EXISTS Trimitere_Raspuns;

DELIMITER //

CREATE PROCEDURE Trimitere_Raspuns(
    IN p_id_Participant INT,
    IN p_data_trimitere DATE
)
BEGIN
    DECLARE v_id_Inscriere INT;
    DECLARE v_Concurs_id INT;
    DECLARE v_NumeParticipant VARCHAR(50);
    DECLARE v_PrenumeParticipant VARCHAR(50);
    DECLARE v_MesajNotificare VARCHAR(100);
    DECLARE v_IdPart_Loc1 INT DEFAULT NULL;
    DECLARE v_IdScor_Loc1 INT DEFAULT NULL;
    DECLARE v_IdPart_Loc2 INT DEFAULT NULL;
    DECLARE v_IdScor_Loc2 INT DEFAULT NULL;
    DECLARE v_IdPart_Loc3 INT DEFAULT NULL;
    DECLARE v_IdScor_Loc3 INT DEFAULT NULL;

    SELECT id_Inscriere INTO v_id_Inscriere 
    FROM Inscrieri 
    WHERE id_Participant = p_id_Participant;

    IF v_id_Inscriere IS NOT NULL THEN
        
        SELECT Concurs_id, nume, prenume 
        INTO v_Concurs_id, v_NumeParticipant, v_PrenumeParticipant
        FROM Participanti 
        WHERE id_Participant = p_id_Participant;

        INSERT INTO Trimiteri_Raspunsuri(data_Trimitere, id_Participant, id_Inscriere)
        VALUES (p_data_trimitere, p_id_Participant, v_id_Inscriere);

        UPDATE Clasament 
        SET punctaj_total_obtinut = punctaj_total_obtinut + 1
        WHERE id_Inscriere = v_id_Inscriere;

        SET v_MesajNotificare = CONCAT(v_NumeParticipant, ' ', v_PrenumeParticipant, ' a rezolvat inca o problema corect! (+1)');
        INSERT INTO Istoric_Concurs(Concurs_id, id_Participant, Notificare)
        VALUES (v_Concurs_id, p_id_Participant, v_MesajNotificare);

        UPDATE Premii SET id_Participant = NULL, id_Scor = NULL WHERE Concurs_id = v_Concurs_id;

        SELECT id_Participant, id_Scor INTO v_IdPart_Loc1, v_IdScor_Loc1
        FROM Clasament
        WHERE punctaj_total_obtinut > 0
        ORDER BY punctaj_total_obtinut DESC, id_Scor ASC LIMIT 1;

        SELECT id_Participant, id_Scor INTO v_IdPart_Loc2, v_IdScor_Loc2
        FROM Clasament
        WHERE punctaj_total_obtinut > 0
        ORDER BY punctaj_total_obtinut DESC, id_Scor ASC LIMIT 1, 1;

        SELECT id_Participant, id_Scor INTO v_IdPart_Loc3, v_IdScor_Loc3
        FROM Clasament
        WHERE punctaj_total_obtinut > 0
        ORDER BY punctaj_total_obtinut DESC, id_Scor ASC LIMIT 2, 1;

        IF v_IdPart_Loc1 IS NOT NULL THEN
            UPDATE Premii 
            SET id_Participant = v_IdPart_Loc1, id_Scor = v_IdScor_Loc1 
            WHERE Concurs_id = v_Concurs_id ORDER BY Premiu_id ASC LIMIT 1;
        END IF;

        IF v_IdPart_Loc2 IS NOT NULL THEN
            UPDATE Premii 
            SET id_Participant = v_IdPart_Loc2, id_Scor = v_IdScor_Loc2 
            WHERE Concurs_id = v_Concurs_id AND Premiu LIKE '%Bicicleta%';
        END IF;

        IF v_IdPart_Loc3 IS NOT NULL THEN
            UPDATE Premii 
            SET id_Participant = v_IdPart_Loc3, id_Scor = v_IdScor_Loc3 
            WHERE Concurs_id = v_Concurs_id AND Premiu LIKE '%Minge%';
        END IF;

        SELECT 'Problema inregistrata cu succes! Clasamentul si premiile au fost actualizate.' AS Status_Operatiune;

    ELSE
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Eroare: Participantul nu este inscris la acest concurs.';
    END IF;

END //

DELIMITER ;