-- CONCEPTUAL FREESQL DATABASE FOR FINAL PROJECT
-- NOTE: Written for exit assignment, not used for the actual project.

-- remove existing tables before recreating them
DROP TABLE Sensor_Event;
DROP TABLE Signal_Phase;
DROP TABLE Sensor;

-- create tables
CREATE TABLE Sensor (
    Sensor_ID NUMBER PRIMARY KEY,
    Sensor_Name VARCHAR2(30) NOT NULL,
    Street VARCHAR2(20) NOT NULL,
    Direction VARCHAR2(10) NOT NULL
);

CREATE TABLE Sensor_Event (
    Event_ID NUMBER PRIMARY KEY,
    Sensor_ID NUMBER NOT NULL,
    Detection_Time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    Vehicle_Detected CHAR(1) NOT NULL,
    CONSTRAINT Sensor_Event_FK
        FOREIGN KEY (Sensor_ID)
        REFERENCES Sensor(Sensor_ID),
    CONSTRAINT Vehicle_Detected_Check
        CHECK (Vehicle_Detected IN ('Y', 'N'))
);

CREATE TABLE Signal_Phase (
    Phase_ID NUMBER PRIMARY KEY,
    Phase_Name VARCHAR2(30) NOT NULL,
    Start_Time TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    Duration_Seconds NUMBER NOT NULL,
    CONSTRAINT Phase_Duration_Check
        CHECK (Duration_Seconds > 0)
);

-- insert sample records
INSERT INTO Sensor VALUES (1, 'Blue North', 'Blue', 'North');
INSERT INTO Sensor VALUES (2, 'Blue South', 'Blue', 'South');
INSERT INTO Sensor VALUES (3, 'Purple East', 'Purple', 'East');
INSERT INTO Sensor VALUES (4, 'Purple West', 'Purple', 'West');

INSERT INTO Sensor_Event
    (Event_ID, Sensor_ID, Vehicle_Detected)
VALUES (1, 1, 'Y');

INSERT INTO Sensor_Event
    (Event_ID, Sensor_ID, Vehicle_Detected)
VALUES (2, 3, 'Y');

INSERT INTO Signal_Phase
    (Phase_ID, Phase_Name, Duration_Seconds)
VALUES (1, 'BLUE_GREEN', 30);

INSERT INTO Signal_Phase
    (Phase_ID, Phase_Name, Duration_Seconds)
VALUES (2, 'BLUE_YELLOW', 3);

COMMIT;

-- retrieve stored information
SELECT *
FROM Sensor;

SELECT
    E.Event_ID,
    S.Sensor_Name,
    E.Detection_Time,
    E.Vehicle_Detected
FROM Sensor_Event E
JOIN Sensor S
    ON E.Sensor_ID = S.Sensor_ID;

SELECT *
FROM Signal_Phase;

-- update and delete records
UPDATE Sensor_Event
SET Vehicle_Detected = 'Y'
WHERE Event_ID = 1;

DELETE FROM Sensor_Event
WHERE Event_ID = 2;

COMMIT;

-- demonstrate validation (should fail)
INSERT INTO Sensor_Event
    (Event_ID, Sensor_ID, Vehicle_Detected)
VALUES (3, 99, 'Y');
