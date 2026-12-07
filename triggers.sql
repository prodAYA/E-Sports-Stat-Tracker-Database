-- Run this entire script to setup custom triggers


USE esports_stat_tracker;

DELIMITER //

-- Trigger 1: This Trigger handles calculating and updating a player's rating upon every time a new match stat is added for that player
CREATE TRIGGER trg_update_player_rating
    AFTER INSERT ON player_match_stats
    FOR EACH ROW
    BEGIN
        DECLARE match_rating DECIMAL(4,2);

        SET match_rating = 0.50 + ((NEW.kills / GREATEST(NEW.deaths, 1)) * 0.30) + (NEW.assists * 0.03) + ((NEW.plants + NEW.defuses) * 0.05);

        UPDATE players
        SET
            player_rating = ROUND(((player_rating * matches_played) + match_rating) / (matches_played + 1), 2),
            matches_played = matches_played + 1
        WHERE player_id = NEW.player_id;
    END//


-- Trigger 2: This trigger ensures that before a new roster signing is added, the player and the team are eligible to make signings / get signed
CREATE TRIGGER trg_validate_roster_signing
    BEFORE INSERT ON team_rosters
    FOR EACH ROW
    BEGIN
        DECLARE v_player_status VARCHAR(20);
        DECLARE v_team_status VARCHAR(20);

        SELECT status INTO v_player_status
        FROM players
        WHERE player_id = NEW.player_id;

        SELECT status INTO v_team_status
        FROM teams
        WHERE team_id = NEW.team_id;

        IF v_team_status = 'Disbanded' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Cannot sign a player to a disbanded team.';
        END IF;

        IF v_player_status = 'Retired' AND NEW.role_status <> 'Coach' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Retired players can only be signed in a Coach role.';
        END IF;
    END//

DELIMITER ;