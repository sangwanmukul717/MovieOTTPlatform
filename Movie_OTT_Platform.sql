CREATE DATABASE IF NOT EXISTS ott_streaming_db;
USE ott_streaming_db;

-- 1. Account information
CREATE TABLE app_user (
    user_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(80) NOT NULL,
    middle_name VARCHAR(80),
    last_name VARCHAR(80) NOT NULL,
    email VARCHAR(254) NOT NULL UNIQUE,
    phone VARCHAR(30),
    password_hash VARCHAR(255) NOT NULL,
    registration_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    account_status VARCHAR(20) NOT NULL,
    date_of_birth DATE,
    CONSTRAINT chk_user_status
        CHECK (account_status IN ('Active','Suspended','Closed'))
) ENGINE=InnoDB;

-- 2. Viewing profiles
CREATE TABLE profile (
    profile_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    profile_name VARCHAR(80) NOT NULL,
    profile_type VARCHAR(10) NOT NULL,
    language_preference VARCHAR(40),
    maturity_level VARCHAR(20),
    profile_pin VARCHAR(255),
    created_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    CONSTRAINT uq_profile_name UNIQUE (user_id, profile_name),
    CONSTRAINT chk_profile_type CHECK (profile_type IN ('Adult','Kids')),
    CONSTRAINT fk_profile_user FOREIGN KEY (user_id)
        REFERENCES app_user(user_id)
) ENGINE=InnoDB;

-- 3. Subscription plans
CREATE TABLE subscription_plan (
    plan_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    plan_name VARCHAR(100) NOT NULL UNIQUE,
    price DECIMAL(10,2) NOT NULL,
    duration_days INT NOT NULL,
    maximum_screens INT NOT NULL,
    maximum_quality VARCHAR(20) NOT NULL,
    download_allowed BOOLEAN NOT NULL,
    plan_status VARCHAR(12) NOT NULL,
    CONSTRAINT chk_plan_price CHECK (price >= 0),
    CONSTRAINT chk_plan_duration CHECK (duration_days > 0),
    CONSTRAINT chk_plan_screens CHECK (maximum_screens > 0),
    CONSTRAINT chk_plan_status CHECK (plan_status IN ('Active','Inactive'))
) ENGINE=InnoDB;

-- 4. Subscription records
CREATE TABLE subscription (
    subscription_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    user_id BIGINT NOT NULL,
    plan_id BIGINT NOT NULL,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    subscription_status VARCHAR(15) NOT NULL,
    auto_renew BOOLEAN NOT NULL DEFAULT FALSE,
    cancellation_date DATE,
    CONSTRAINT chk_subscription_status
        CHECK (subscription_status IN ('Pending','Active','Expired','Cancelled')),
    CONSTRAINT chk_subscription_dates CHECK (end_date >= start_date),
    CONSTRAINT fk_subscription_user FOREIGN KEY (user_id)
        REFERENCES app_user(user_id),
    CONSTRAINT fk_subscription_plan FOREIGN KEY (plan_id)
        REFERENCES subscription_plan(plan_id)
) ENGINE=InnoDB;

-- 5. Movie catalogue
CREATE TABLE movie (
    movie_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(250) NOT NULL,
    description TEXT,
    release_date DATE,
    duration_minutes INT NOT NULL,
    original_language VARCHAR(60) NOT NULL,
    age_rating VARCHAR(20) NOT NULL,
    content_status VARCHAR(15) NOT NULL,
    country_of_origin VARCHAR(80),
    poster_url TEXT,
    CONSTRAINT chk_movie_duration CHECK (duration_minutes > 0),
    CONSTRAINT chk_movie_status
        CHECK (content_status IN ('Available','Unavailable','Removed'))
) ENGINE=InnoDB;

-- 6. Genre master
CREATE TABLE genre (
    genre_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    genre_name VARCHAR(80) NOT NULL UNIQUE,
    description TEXT,
    genre_status VARCHAR(12) NOT NULL,
    CONSTRAINT chk_genre_status CHECK (genre_status IN ('Active','Inactive'))
) ENGINE=InnoDB;

-- 7. Many-to-many movie and genre mapping
CREATE TABLE movie_genre (
    movie_id BIGINT NOT NULL,
    genre_id BIGINT NOT NULL,
    PRIMARY KEY (movie_id, genre_id),
    CONSTRAINT fk_movie_genre_movie FOREIGN KEY (movie_id)
        REFERENCES movie(movie_id) ON DELETE CASCADE,
    CONSTRAINT fk_movie_genre_genre FOREIGN KEY (genre_id)
        REFERENCES genre(genre_id)
) ENGINE=InnoDB;

-- 8. People associated with movies
CREATE TABLE person (
    person_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(80) NOT NULL,
    middle_name VARCHAR(80),
    last_name VARCHAR(80) NOT NULL,
    date_of_birth DATE,
    gender VARCHAR(30),
    nationality VARCHAR(80),
    biography TEXT
) ENGINE=InnoDB;

-- 9. A person can have different roles in movies
CREATE TABLE movie_credit (
    credit_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    movie_id BIGINT NOT NULL,
    person_id BIGINT NOT NULL,
    role_type VARCHAR(20) NOT NULL,
    character_name VARCHAR(120),
    credit_order INT,
    CONSTRAINT chk_credit_role
        CHECK (role_type IN ('Actor','Director','Writer','Producer')),
    CONSTRAINT chk_credit_order CHECK (credit_order IS NULL OR credit_order >= 0),
    CONSTRAINT fk_credit_movie FOREIGN KEY (movie_id)
        REFERENCES movie(movie_id) ON DELETE CASCADE,
    CONSTRAINT fk_credit_person FOREIGN KEY (person_id)
        REFERENCES person(person_id)
) ENGINE=InnoDB;

-- 10. Individual viewing events
CREATE TABLE watch_history (
    watch_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    profile_id BIGINT NOT NULL,
    movie_id BIGINT NOT NULL,
    watch_start_time TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    watch_end_time TIMESTAMP NULL DEFAULT NULL,
    watched_duration INT NOT NULL DEFAULT 0,
    completion_status VARCHAR(15) NOT NULL,
    last_playback_position INT NOT NULL DEFAULT 0,
    CONSTRAINT chk_watch_duration CHECK (watched_duration >= 0),
    CONSTRAINT chk_watch_position CHECK (last_playback_position >= 0),
    CONSTRAINT chk_watch_status
        CHECK (completion_status IN ('Started','In Progress','Completed')),
    CONSTRAINT chk_watch_times
        CHECK (watch_end_time IS NULL OR watch_end_time >= watch_start_time),
    CONSTRAINT fk_watch_profile FOREIGN KEY (profile_id)
        REFERENCES profile(profile_id),
    CONSTRAINT fk_watch_movie FOREIGN KEY (movie_id)
        REFERENCES movie(movie_id)
) ENGINE=InnoDB;

-- 11. One current rating per profile and movie
CREATE TABLE rating_review (
    rating_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    profile_id BIGINT NOT NULL,
    movie_id BIGINT NOT NULL,
    rating_value DECIMAL(2,1) NOT NULL,
    review_text TEXT,
    rating_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    review_status VARCHAR(15) NOT NULL,
    CONSTRAINT chk_rating_value CHECK (rating_value BETWEEN 0.5 AND 5.0),
    CONSTRAINT uq_rating_profile_movie UNIQUE (profile_id, movie_id),
    CONSTRAINT chk_review_status
        CHECK (review_status IN ('Visible','Hidden','Removed')),
    CONSTRAINT fk_rating_profile FOREIGN KEY (profile_id)
        REFERENCES profile(profile_id),
    CONSTRAINT fk_rating_movie FOREIGN KEY (movie_id)
        REFERENCES movie(movie_id)
) ENGINE=InnoDB;

-- 12. Watchlist with historical removed entries
CREATE TABLE watchlist_item (
    watchlist_item_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    profile_id BIGINT NOT NULL,
    movie_id BIGINT NOT NULL,
    added_date DATE NOT NULL DEFAULT (CURRENT_DATE),
    removed_date DATE,
    watchlist_status VARCHAR(12) NOT NULL,
    active_movie_id BIGINT GENERATED ALWAYS AS (
        CASE WHEN watchlist_status = 'Active' THEN movie_id ELSE NULL END
    ) STORED,
    CONSTRAINT chk_watchlist_status CHECK (watchlist_status IN ('Active','Removed')),
    CONSTRAINT chk_watchlist_dates
        CHECK (removed_date IS NULL OR removed_date >= added_date),
    CONSTRAINT uq_active_watchlist_pair UNIQUE (profile_id, active_movie_id),
    CONSTRAINT fk_watchlist_profile FOREIGN KEY (profile_id)
        REFERENCES profile(profile_id),
    CONSTRAINT fk_watchlist_movie FOREIGN KEY (movie_id)
        REFERENCES movie(movie_id)
) ENGINE=InnoDB;

-- 13. Subscription payments
CREATE TABLE payment (
    payment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    subscription_id BIGINT NOT NULL,
    payment_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount DECIMAL(10,2) NOT NULL,
    payment_method VARCHAR(30) NOT NULL,
    transaction_reference VARCHAR(120) UNIQUE,
    payment_status VARCHAR(15) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'INR',
    CONSTRAINT chk_payment_status
        CHECK (payment_status IN ('Successful','Failed','Pending')),
    CONSTRAINT chk_successful_payment CHECK (
        payment_status <> 'Successful'
        OR (amount > 0 AND transaction_reference IS NOT NULL
            AND CHAR_LENGTH(TRIM(transaction_reference)) > 0)
    ),
    CONSTRAINT fk_payment_subscription FOREIGN KEY (subscription_id)
        REFERENCES subscription(subscription_id)
) ENGINE=InnoDB;



-- PHASE 3: Sample data and verification queries
-- Run after 02_phase3_schema.sql on a fresh database.
USE ott_streaming_db;

-- Sample password hashes are placeholders for classroom use only.
INSERT INTO app_user
    (user_id, first_name, middle_name, last_name, email, phone,
     password_hash, registration_date, account_status, date_of_birth)
VALUES
    (1,'Aarav',NULL,'Sharma','aarav@example.com','9876500001',
     'demo_hash_1','2025-01-10','Active','2001-05-12'),
    (2,'Divya',NULL,'Verma','divya@example.com','9876500002',
     'demo_hash_2','2025-02-15','Active','1999-09-20');

INSERT INTO profile
    (profile_id, user_id, profile_name, profile_type,
     language_preference, maturity_level, created_date, is_active)
VALUES
    (1,1,'Aarav','Adult','Hindi','Adult','2025-01-10',TRUE),
    (2,1,'Kids','Kids','English','Kids','2025-01-10',TRUE),
    (3,2,'Divya','Adult','English','Adult','2025-02-15',TRUE);

INSERT INTO subscription_plan
    (plan_id, plan_name, price, duration_days, maximum_screens,
     maximum_quality, download_allowed, plan_status)
VALUES
    (1,'Mobile Monthly',149.00,30,1,'HD',FALSE,'Active'),
    (2,'Premium Annual',1499.00,365,4,'4K',TRUE,'Active');

-- Historical subscriptions are included for reporting.
INSERT INTO subscription
    (subscription_id, user_id, plan_id, start_date, end_date,
     subscription_status, auto_renew)
VALUES
    (1,1,1,'2025-03-01','2025-03-31','Expired',FALSE),
    (2,2,2,'2025-01-05','2026-01-05','Active',TRUE);

INSERT INTO movie
    (movie_id, title, description, release_date, duration_minutes,
     original_language, age_rating, content_status, country_of_origin)
VALUES
    (1,'Beyond the Stars','A space adventure.','2024-06-10',142,
     'English','PG','Available','USA'),
    (2,'The Last Journey','A journey through family memories.','2024-11-20',120,
     'Hindi','U','Available','India');

INSERT INTO genre (genre_id, genre_name, description, genre_status)
VALUES
    (1,'Adventure','Travel and exploration','Active'),
    (2,'Sci-Fi','Science fiction stories','Active'),
    (3,'Drama','Character-driven stories','Active');

INSERT INTO movie_genre (movie_id, genre_id)
VALUES (1,1),(1,2),(2,3);

INSERT INTO person
    (person_id, first_name, middle_name, last_name, date_of_birth,
     gender, nationality, biography)
VALUES
    (1,'Rohan',NULL,'Mehta','1985-04-12','Male','Indian','Film actor.'),
    (2,'Nina',NULL,'Kapoor','1980-08-21','Female','Indian','Film director.');

INSERT INTO movie_credit
    (credit_id, movie_id, person_id, role_type, character_name, credit_order)
VALUES
    (1,1,1,'Actor','Arjun',1),
    (2,1,2,'Director',NULL,1),
    (3,2,2,'Director',NULL,1);

INSERT INTO watch_history
    (watch_id, profile_id, movie_id, watch_start_time, watch_end_time,
     watched_duration, completion_status, last_playback_position)
VALUES
    (1,3,1,'2025-03-12 10:00:00','2025-03-12 12:22:00',142,'Completed',142),
    (2,1,2,'2025-03-10 20:00:00','2025-03-10 21:00:00',60,'In Progress',60);

INSERT INTO rating_review
    (rating_id, profile_id, movie_id, rating_value, review_text,
     rating_date, review_status)
VALUES
    (1,3,1,4.5,'Engaging story and performances.',
     '2025-03-12 10:00:00','Visible'),
    (2,1,2,4.0,'Enjoyed the visuals.',
     '2025-03-12 11:00:00','Visible');

INSERT INTO watchlist_item
    (watchlist_item_id, profile_id, movie_id, added_date, watchlist_status)
VALUES
    (1,1,1,'2025-03-12','Active'),
    (2,3,2,'2025-03-12','Active');

INSERT INTO payment
    (payment_id, subscription_id, payment_date, amount, payment_method,
     transaction_reference, payment_status, currency)
VALUES
    (1,1,'2025-03-01 09:00:00',149.00,'UPI','TXN-OTT-0001','Successful','INR'),
    (2,2,'2025-03-05 09:30:00',1499.00,'Card','TXN-OTT-0002','Successful','INR');

-- 1. Confirm all tables exist
SHOW TABLES;

-- 2. Inspect table definitions
DESCRIBE app_user;
DESCRIBE profile;
DESCRIBE movie;
DESCRIBE rating_review;
DESCRIBE payment;

-- 3. Available movies with their genres
SELECT m.title, g.genre_name
FROM movie AS m
JOIN movie_genre AS mg ON mg.movie_id = m.movie_id
JOIN genre AS g ON g.genre_id = mg.genre_id
WHERE m.content_status = 'Available'
ORDER BY m.title, g.genre_name;

-- 4. Average rating and count for each movie
SELECT m.title,
       ROUND(AVG(r.rating_value),2) AS average_rating,
       COUNT(r.rating_id) AS rating_count
FROM movie AS m
LEFT JOIN rating_review AS r
    ON r.movie_id = m.movie_id AND r.review_status = 'Visible'
GROUP BY m.movie_id, m.title
ORDER BY (average_rating IS NULL), average_rating DESC;

-- 5. Viewing history for profiles
SELECT p.profile_name, m.title, w.watch_start_time,
       w.watched_duration, w.completion_status
FROM watch_history AS w
JOIN profile AS p ON p.profile_id = w.profile_id
JOIN movie AS m ON m.movie_id = w.movie_id
ORDER BY w.watch_start_time DESC;

-- 6. Subscriptions with user and plan details
SELECT u.email, sp.plan_name, s.start_date,
       s.end_date, s.subscription_status
FROM subscription AS s
JOIN app_user AS u ON u.user_id = s.user_id
JOIN subscription_plan AS sp ON sp.plan_id = s.plan_id
ORDER BY s.start_date DESC;

-- 7. Payments for each subscription
SELECT s.subscription_id, p.payment_id, p.payment_date,
       p.amount, p.payment_method, p.payment_status,
       p.transaction_reference
FROM subscription AS s
JOIN payment AS p ON p.subscription_id = s.subscription_id
ORDER BY p.payment_date DESC;

-- 8. Movie credits with full names
SELECT m.title, CONCAT_WS(' ',p.first_name,p.middle_name,p.last_name)
       AS person_name, c.role_type, c.character_name
FROM movie_credit AS c
JOIN movie AS m ON m.movie_id = c.movie_id
JOIN person AS p ON p.person_id = c.person_id
ORDER BY m.title, c.credit_order;

-- 9. Active watchlist entries
SELECT p.profile_name, m.title, w.added_date
FROM watchlist_item AS w
JOIN profile AS p ON p.profile_id = w.profile_id
JOIN movie AS m ON m.movie_id = w.movie_id
WHERE w.watchlist_status = 'Active';

-- 10. Derived completion percentage
SELECT w.watch_id, m.title,
       LEAST(100.00,ROUND(w.last_playback_position /
                           m.duration_minutes * 100,2)) AS completion_percentage
FROM watch_history AS w
JOIN movie AS m ON m.movie_id = w.movie_id;

USE ott_streaming_db;

DROP PROCEDURE IF EXISTS sp_profile_watch_report;
DROP PROCEDURE IF EXISTS sp_movie_rating_report;
DROP PROCEDURE IF EXISTS sp_create_subscription;
DROP PROCEDURE IF EXISTS sp_record_payment;
DROP FUNCTION IF EXISTS fn_movie_average_rating;
DROP FUNCTION IF EXISTS fn_watch_completion_percentage;
DROP TRIGGER IF EXISTS trg_validate_rating_before_insert;
DROP TRIGGER IF EXISTS trg_validate_watch_history_before_insert;

DELIMITER $$

-- 1. Cursor: process each active profile
CREATE PROCEDURE sp_profile_watch_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_profile_id BIGINT;
    DECLARE v_profile_name VARCHAR(80);
    DECLARE v_watch_count INT DEFAULT 0;
    DECLARE v_total_minutes BIGINT DEFAULT 0;

    DECLARE cur_profiles CURSOR FOR
        SELECT profile_id, profile_name
        FROM profile
        WHERE is_active = 1
        ORDER BY profile_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_profile_watch_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_profile_watch_report;
    CREATE TEMPORARY TABLE tmp_profile_watch_report (
        profile_id BIGINT,
        profile_name VARCHAR(80),
        total_watch_events INT,
        total_watched_minutes BIGINT
    );

    OPEN cur_profiles;
    profile_loop: LOOP
        FETCH cur_profiles INTO v_profile_id, v_profile_name;
        IF v_done = 1 THEN
            LEAVE profile_loop;
        END IF;

        -- COUNT and SUM return a row even when no events exist.
        SELECT COUNT(*), COALESCE(SUM(watched_duration),0)
        INTO v_watch_count, v_total_minutes
        FROM watch_history
        WHERE profile_id = v_profile_id;

        INSERT INTO tmp_profile_watch_report
        VALUES (v_profile_id,v_profile_name,v_watch_count,v_total_minutes);
    END LOOP;
    CLOSE cur_profiles;

    SELECT * FROM tmp_profile_watch_report ORDER BY profile_id;
    DROP TEMPORARY TABLE tmp_profile_watch_report;
END$$

-- 2. Cursor: process each movie and its visible ratings
CREATE PROCEDURE sp_movie_rating_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_movie_id BIGINT;
    DECLARE v_title VARCHAR(250);
    DECLARE v_avg DECIMAL(4,2);
    DECLARE v_count INT;

    DECLARE cur_movies CURSOR FOR
        SELECT movie_id, title FROM movie ORDER BY movie_id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_movie_rating_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_movie_rating_report;
    CREATE TEMPORARY TABLE tmp_movie_rating_report (
        movie_id BIGINT,
        movie_title VARCHAR(250),
        average_rating DECIMAL(4,2),
        rating_count INT
    );

    OPEN cur_movies;
    movie_loop: LOOP
        FETCH cur_movies INTO v_movie_id, v_title;
        IF v_done = 1 THEN
            LEAVE movie_loop;
        END IF;

        SELECT COALESCE(ROUND(AVG(rating_value),2),0), COUNT(*)
        INTO v_avg, v_count
        FROM rating_review
        WHERE movie_id = v_movie_id
          AND review_status = 'Visible';

        INSERT INTO tmp_movie_rating_report
        VALUES (v_movie_id,v_title,v_avg,v_count);
    END LOOP;
    CLOSE cur_movies;

    SELECT * FROM tmp_movie_rating_report ORDER BY movie_id;
    DROP TEMPORARY TABLE tmp_movie_rating_report;
END$$

-- 3. Stored procedure: validate and create a subscription
-- A new subscription is Pending until a successful payment is recorded.
CREATE PROCEDURE sp_create_subscription(
    IN p_user_id BIGINT,
    IN p_plan_id BIGINT,
    IN p_start_date DATE,
    IN p_end_date DATE,
    IN p_auto_renew BOOLEAN,
    OUT p_new_subscription_id BIGINT
)
BEGIN
    DECLARE v_user_count INT DEFAULT 0;
    DECLARE v_plan_count INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_new_subscription_id = NULL;
        RESIGNAL;
    END;

    SET p_new_subscription_id = NULL;
    IF p_start_date IS NULL OR p_end_date IS NULL
       OR p_end_date < p_start_date THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid subscription dates';
    END IF;

    SELECT COUNT(*) INTO v_user_count
    FROM app_user
    WHERE user_id = p_user_id AND account_status = 'Active';
    IF v_user_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'User does not exist or is not active';
    END IF;

    SELECT COUNT(*) INTO v_plan_count
    FROM subscription_plan
    WHERE plan_id = p_plan_id AND plan_status = 'Active';
    IF v_plan_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Plan does not exist or is not active';
    END IF;

    INSERT INTO subscription
        (user_id,plan_id,start_date,end_date,subscription_status,
         auto_renew,cancellation_date)
    VALUES
        (p_user_id,p_plan_id,p_start_date,p_end_date,'Pending',
         COALESCE(p_auto_renew,FALSE),NULL);
    SET p_new_subscription_id = LAST_INSERT_ID();
END$$

-- 4. Stored procedure: record a subscription payment
CREATE PROCEDURE sp_record_payment(
    IN p_subscription_id BIGINT,
    IN p_amount DECIMAL(10,2),
    IN p_payment_method VARCHAR(30),
    IN p_transaction_reference VARCHAR(120),
    IN p_currency CHAR(3),
    OUT p_new_payment_id BIGINT
)
BEGIN
    DECLARE v_subscription_count INT DEFAULT 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        SET p_new_payment_id = NULL;
        RESIGNAL;
    END;

    SET p_new_payment_id = NULL;
    IF p_amount IS NULL OR p_amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment amount must be greater than zero';
    END IF;
    IF p_payment_method IS NULL OR TRIM(p_payment_method) = ''
       OR p_transaction_reference IS NULL
       OR TRIM(p_transaction_reference) = ''
       OR p_currency IS NULL OR CHAR_LENGTH(TRIM(p_currency)) <> 3 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment method, reference and currency are required';
    END IF;

    SELECT COUNT(*) INTO v_subscription_count
    FROM subscription
    WHERE subscription_id = p_subscription_id;
    IF v_subscription_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Subscription does not exist';
    END IF;

    INSERT INTO payment
        (subscription_id,payment_date,amount,payment_method,
         transaction_reference,payment_status,currency)
    VALUES
        (p_subscription_id,CURRENT_TIMESTAMP,p_amount,p_payment_method,
         p_transaction_reference,'Successful',UPPER(TRIM(p_currency)));
    SET p_new_payment_id = LAST_INSERT_ID();
END$$

-- 5. Function: average of visible movie ratings
CREATE FUNCTION fn_movie_average_rating(p_movie_id BIGINT)
RETURNS DECIMAL(4,2)
READS SQL DATA
BEGIN
    DECLARE v_average DECIMAL(4,2) DEFAULT 0.00;
    DECLARE v_movie_count INT DEFAULT 0;

    IF p_movie_id IS NULL OR p_movie_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Movie ID must be a positive number';
    END IF;

    SELECT COUNT(*) INTO v_movie_count
    FROM movie WHERE movie_id = p_movie_id;
    IF v_movie_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Movie ID does not exist';
    END IF;

    SELECT COALESCE(ROUND(AVG(rating_value),2),0)
    INTO v_average
    FROM rating_review
    WHERE movie_id = p_movie_id AND review_status = 'Visible';
    RETURN v_average;
END$$

-- 6. Function: calculate viewing completion as a percentage
CREATE FUNCTION fn_watch_completion_percentage(p_watch_id BIGINT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_position INT DEFAULT 0;
    DECLARE v_duration INT DEFAULT 0;
    DECLARE v_watch_count INT DEFAULT 0;

    IF p_watch_id IS NULL OR p_watch_id <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Watch ID must be a positive number';
    END IF;

    SELECT COUNT(*) INTO v_watch_count
    FROM watch_history WHERE watch_id = p_watch_id;
    IF v_watch_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Watch history record does not exist';
    END IF;

    SELECT w.last_playback_position, m.duration_minutes
    INTO v_position, v_duration
    FROM watch_history AS w
    JOIN movie AS m ON m.movie_id = w.movie_id
    WHERE w.watch_id = p_watch_id;

    IF v_duration IS NULL OR v_duration <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Movie duration must be greater than zero';
    END IF;
    RETURN LEAST(100.00,ROUND(v_position / v_duration * 100,2));
END$$

-- 7. Trigger: validate a new rating
CREATE TRIGGER trg_validate_rating_before_insert
BEFORE INSERT ON rating_review
FOR EACH ROW
BEGIN
    DECLARE v_movie_status VARCHAR(15) DEFAULT NULL;

    IF NEW.rating_value < 1.0 OR NEW.rating_value > 5.0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Rating must be between 1.0 and 5.0';
    END IF;

    SELECT MAX(content_status) INTO v_movie_status
    FROM movie WHERE movie_id = NEW.movie_id;
    IF v_movie_status IS NULL OR v_movie_status <> 'Available' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'A rating requires an available movie';
    END IF;
END$$

-- 8. Trigger: validate a new viewing event
CREATE TRIGGER trg_validate_watch_history_before_insert
BEFORE INSERT ON watch_history
FOR EACH ROW
BEGIN
    DECLARE v_movie_duration INT DEFAULT NULL;

    SELECT MAX(duration_minutes) INTO v_movie_duration
    FROM movie WHERE movie_id = NEW.movie_id;
    IF v_movie_duration IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Movie does not exist';
    END IF;

    IF NEW.watched_duration < 0 OR NEW.last_playback_position < 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Watched duration and position cannot be negative';
    END IF;
    IF NEW.watched_duration > v_movie_duration
       OR NEW.last_playback_position > v_movie_duration THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Viewing progress cannot exceed the movie duration';
    END IF;
    IF NEW.completion_status = 'Completed'
       AND NEW.last_playback_position < v_movie_duration THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Completed viewing must reach the movie duration';
    END IF;
END$$

DELIMITER ;



-- PHASE 4: Run examples after installing the stored programs.
USE ott_streaming_db;

-- Cursor reports
CALL sp_profile_watch_report();
CALL sp_movie_rating_report();

-- Create a pending subscription and read the OUT parameter.
START TRANSACTION;
SET @new_subscription_id = NULL;
CALL sp_create_subscription(
    1, 1, '2026-12-10', '2027-01-10', TRUE,
    @new_subscription_id
);
SELECT @new_subscription_id AS created_subscription_id;

-- Record a payment using the new subscription ID.
-- Choose a new reference if you keep the transaction.
SET @new_payment_id = NULL;
SET @reference = CONCAT('DEMO-', UUID());
CALL sp_record_payment(
    @new_subscription_id, 499.00, 'UPI',
    @reference, 'INR', @new_payment_id
);
SELECT @new_payment_id AS created_payment_id;

-- Activate only after a successful payment has been recorded.
UPDATE subscription AS s
SET subscription_status = 'Active'
WHERE s.subscription_id = @new_subscription_id
  AND s.subscription_status = 'Pending'
  AND EXISTS (
      SELECT 1 FROM payment AS p
      WHERE p.subscription_id = s.subscription_id
        AND p.payment_status = 'Successful'
  );
SELECT subscription_id, subscription_status
FROM subscription
WHERE subscription_id = @new_subscription_id;


ROLLBACK;


SELECT fn_movie_average_rating(1) AS average_rating;
SELECT fn_watch_completion_percentage(1) AS completion_percentage;


START TRANSACTION;
INSERT INTO rating_review
    (profile_id,movie_id,rating_value,review_text,rating_date,review_status)
VALUES (2,1,4.5,'Phase 4 trigger test',CURRENT_TIMESTAMP,'Visible');
SELECT * FROM rating_review WHERE profile_id = 2 AND movie_id = 1;
ROLLBACK;


START TRANSACTION;
INSERT INTO watch_history
    (profile_id,movie_id,watch_start_time,watch_end_time,
     watched_duration,completion_status,last_playback_position)
VALUES (1,1,CURRENT_TIMESTAMP,NULL,30,'In Progress',30);
ROLLBACK;

SHOW PROCEDURE STATUS WHERE Db = 'ott_streaming_db';
SHOW FUNCTION STATUS WHERE Db = 'ott_streaming_db';
SHOW TRIGGERS FROM ott_streaming_db;



