USE esports_stat_tracker;




-- 1. CREATE (INSERT): Log a new record for post-match stats for Doki (player_id = 1) in Match ID 11
-- This query automatically fires the trigger trg_update_player_rating to update career rating & matches_played for Doki in the players table

-- run this query before and after the query below to see how the trigger changes Doki's player_rating
SELECT players.player_rating FROM players WHERE player_id = 1;

INSERT INTO player_match_stats (player_id, match_id, kills, deaths, assists, plants, defuses)
VALUES (1, 11, 32, 10, 8, 4, 2);

SELECT players.player_rating FROM players WHERE player_id = 1;

-- These two queries demonstrate how the trigger trg_validate_roster_signing handles invalid inserts on the team_rosters table
-- Test Case A: Blocks signing an active player (Doki, player_id = 1) to a disbanded team (TSM, team_id = 6)
-- Expected Error: [45000][1644] Cannot sign a player to a disbanded team.
INSERT INTO team_rosters (team_id, player_id, join_date, role_status)
VALUES (6, 1, '2026-12-12', 'Active');

-- Test Case B: Blocks signing a retired player (Pengu, player_id = 15) as an Active player on G2 Esports (team_id = 1)
-- Expected Error: [45000][1644] Retired players can only be signed in a Coach role.
INSERT INTO team_rosters (team_id, player_id, join_date, role_status)
VALUES (1, 15, '2026-12-12', 'Active');



-- 2. UPDATE: Mark scheduled Match 11 (G2 Esports vs. Team BDS) as Completed
UPDATE matches
SET winning_team_id = 1, status = 'Completed'
WHERE match_id = 11;

-- run this query to see the result of the update above
SELECT * FROM matches WHERE match_id = 11;

-- UPDATE (via Stored Procedure): Transfer a player to a another team's roster and close their prior contract
CALL TransferPlayer('Callout', 'Wildcard', '2026-12-12', 'Bench');

-- run this query to see the result of the update above
CALL GetTeamRoster('Wildcard');



-- 3. DELETE: Remove a scheduled Match from the Matches Table
-- run this query before and after the DELETE to say the change
SELECT * FROM matches WHERE match_id = 12;

DELETE FROM matches
WHERE match_id = 12 AND status = 'Scheduled';

SELECT * FROM matches WHERE match_id = 12;

-- records that would be in the team and player match stats table for match ID 12 will also be deleted as they are set to cascade
