USE esports_stat_tracker;

-- Run these scripts to set up custom procedures, ill explain what each one does

DELIMITER //

-- This Procedure Transfers a player from one team to another

CREATE PROCEDURE TransferPlayer(IN p_player_ign VARCHAR(255),
                                p_new_team_name VARCHAR(255),
                                p_transfer_date DATE,
                                p_role ENUM('Active', 'Bench', 'Coach', 'Substitute'))
BEGIN

    DECLARE p_player_id INT;
    DECLARE p_team_id INT;

    SELECT player_id INTO p_player_id FROM players
    WHERE in_game_name = p_player_ign;

    SELECT team_id INTO p_team_id FROM teams
    WHERE team_name = p_new_team_name;

    -- Validate whether the target player and team even exist in the DB
    IF p_player_id IS NULL OR p_team_id IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Player IGN or Team Name not found';
    END IF;

    -- Close the Target Player's current contract from team_rosters
    UPDATE team_rosters
    SET leave_date = p_transfer_date
    WHERE player_id = p_player_id AND leave_date IS NULL;

    -- Add a record to team_rosters to reflect the new signing
    INSERT INTO team_rosters (team_id, player_id, join_date, role_status)
    VALUES (p_team_id, p_player_id, p_transfer_date, p_role);

END//


-- This Procedure returns all players currently signed to a specific team
CREATE PROCEDURE GetTeamRoster(IN p_team_name VARCHAR(255))
BEGIN

    DECLARE p_team_id INT;

    -- Validate whether the target team even exists in the DB
    IF NOT EXISTS(SELECT 1 FROM teams WHERE team_name = p_team_name) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Team Name not found';
    END IF;

    SELECT team_id INTO p_team_id FROM teams
    WHERE team_name = p_team_name;

    -- Select all the current players on that team
    SELECT p.in_game_name, p.real_name, p.nationality, p.player_rating, tr.join_date, tr.role_status
    FROM team_rosters tr
    JOIN players p ON p.player_id = tr.player_id
    WHERE tr.team_id = p_team_id AND leave_date IS NULL;

END //

-- This procedure returns detailed all-time statistics for a specific player
CREATE PROCEDURE GetPlayerCareerStats(IN p_ign VARCHAR(255))
BEGIN

    -- Validate whether the Target player even exists in the DB
    IF NOT EXISTS(SELECT 1 FROM players WHERE in_game_name = p_ign) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Player IGN not found';
    END IF;

    -- use SUM and ROUND to calculate stats across all matches played by target player
    SELECT p.in_game_name, p.matches_played, p.player_rating,
           SUM(pms.kills) AS total_kills, SUM(pms.deaths) total_deaths,
           ROUND((SUM(pms.kills)/SUM(pms.deaths)), 2) AS KD_ratio,
           SUM(pms.plants) AS total_plants, SUM(pms.defuses) AS total_defuses
    FROM players p
    LEFT JOIN player_match_stats pms ON pms.player_id = p.player_id
    WHERE p.in_game_name = p_ign
    GROUP BY p.player_id;


END //

DELIMITER ;

-- Test Calls

CALL GetPlayerCareerStats('Spoit');
CALL GetTeamRoster('Wildcard');
CALL TransferPlayer('Callout', 'Wildcard', CURDATE(), 'Bench')