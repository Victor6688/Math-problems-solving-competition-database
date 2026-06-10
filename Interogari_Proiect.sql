#1. Sa se afiseze top 3 participanti inscrisi la concurs, avand un singur prenume si cu cel mai mare scor.

SELECT p.id_Participant, I.id_Inscriere, p.nume, p.prenume, c.punctaj_total_obtinut from Participanti p
INNER JOIN Inscrieri I on p.id_Participant=I.id_Participant
INNER JOIN Clasament c on I.id_Inscriere=c.id_Inscriere
WHERE p.prenume NOT LIKE '%-%'	
ORDER BY c.punctaj_total_obtinut DESC
LIMIT 3	

#2. Sa se numere raspunsurile fiecarui participant, trimise pe 8 iunie 2026 si 9 iunie 2026.

SELECT p.id_Participant, I.id_Inscriere,t.data_Trimitere, count(t.data_Trimitere) from Participanti p
INNER JOIN Inscrieri I on p.id_Participant=I.id_Participant
INNER JOIN Trimiteri_Raspunsuri t on I.id_Inscriere=t.id_Inscriere
WHERE t.data_Trimitere IN('2026-06-08','2026-06-09')
GROUP BY p.id_Participant,I.id_Inscriere,t.data_Trimitere;

#3. Sa se afiseze numai notificarile legate de un anumit participant, cu tot cu ID-UL participantului, ID-UL inscrierii participantului si ID-UL concursului (participantul cu ID-ul 1).

SELECT Ist.id_notificare, p.id_Participant, I.id_Inscriere, c.Concurs_id, Ist.Notificare from Participanti p
INNER JOIN Inscrieri I on p.id_Participant=I.id_Participant
INNER JOIN Istoric_Concurs Ist on p.id_Participant=Ist.id_Participant
INNER JOIN Concursuri c on Ist.Concurs_id=c.Concurs_id
where Ist.id_Participant=1