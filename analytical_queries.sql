USE esports_stat_tracker;

-- First, create some useful Indexes to speed up query filtering
CREATE INDEX IF NOT EXISTS idx_rosters_leave_date ON team_rosters(leave_date);
CREATE INDEX IF NOT EXISTS idx_players_rating ON players(player_rating);
CREATE INDEX IF NOT EXISTS idx_tournaments_status ON tournaments(status);

-- This Query shows and ranks each active professional team based off of how many SI points they earned
SELECT tm.team_name, tm.region,
    COUNT(ts.tournament_id) AS tournaments_played,
    SUM(ts.si_points_earned) AS total_si_points,
    SUM(ts.winnings) AS total_prize_winnings,
    ROUND(AVG(ts.final_placement), 1) AS avg_placement,
    CASE
        WHEN SUM(ts.si_points_earned) >= 800 THEN 'Title Contender'
        WHEN SUM(ts.si_points_earned) >= 400 THEN 'Playoff Contender'
        ELSE 'Challenger'
    END AS competitive_tier
FROM teams tm
JOIN tournament_standings ts ON tm.team_id = ts.team_id
JOIN tournaments tr ON ts.tournament_id = tr.tournament_id
WHERE tr.status = 'Completed'
GROUP BY tm.team_id
HAVING SUM(ts.si_points_earned) > 0
ORDER BY total_si_points DESC, total_prize_winnings DESC;

-- This Query shows you the overall match performance for teams that have played 2 or more matches
SELECT
    tm.team_name, tm.region,
    COUNT(DISTINCT m.match_id) AS matches_played,
    SUM(tms.attack_rounds_won) AS total_attack_rounds_won,
    SUM(tms.defense_rounds_won) AS total_defense_rounds_won,
    ROUND((SUM(tms.rounds_won) / (SUM(tms.rounds_won) + SUM(tms.rounds_lost))) * 100, 1) AS round_win_percentage,
    SUM(
        IF(
            tm.team_id = m.winning_team_id
            AND m.stage IN ('Quarterfinal', 'Semifinal', 'Grand Final'),
            1, 0
        )
    ) AS playoff_match_wins
FROM teams tm
JOIN team_match_stats tms ON tm.team_id = tms.team_id
JOIN matches m ON tms.match_id = m.match_id
WHERE m.status = 'Completed' AND tm.status = 'Active'
GROUP BY tm.team_id
HAVING COUNT(DISTINCT m.match_id) >= 2
ORDER BY round_win_percentage DESC, playoff_match_wins DESC;

-- This Query shows us the performance of all above average professional players in play-off matches only
SELECT
    p.in_game_name, tm.team_name AS current_team,
    p.player_rating AS career_rating,
    SUM(pms.kills) AS playoff_kills,
    SUM(pms.deaths) AS playoff_deaths,
    ROUND(SUM(pms.kills) / SUM(pms.deaths), 2) AS playoff_kd,
    SUM(pms.plants + pms.defuses) AS objective_plays
FROM players p
JOIN player_match_stats pms ON p.player_id = pms.player_id
JOIN matches m ON pms.match_id = m.match_id
JOIN team_rosters tr ON p.player_id = tr.player_id
JOIN teams tm ON tr.team_id = tm.team_id
WHERE m.stage IN ('Quarterfinal', 'Semifinal', 'Grand Final')
  AND tr.leave_date IS NULL
  AND p.player_rating > (SELECT AVG(player_rating) FROM players)
GROUP BY p.player_id
ORDER BY playoff_kd DESC;


-- This Query shows you the last contract for retired players where they played as an active player, not a coach
SELECT p.in_game_name, p.real_name, p.matches_played, p.status,
       MAX(tr.leave_date) AS last_contract_end,
       (
            SELECT tm2.team_name FROM teams tm2
            JOIN team_rosters tr2 ON tm2.team_id = tr2.team_id
            WHERE tr2.player_id = p.player_id
                AND tr2.role_status IN ('Active', 'Bench', 'Substitute')
            ORDER BY tr2.leave_date DESC
            LIMIT 1
       ) AS last_team,
       COUNT(DISTINCT tr.team_id) AS teams_played_for
FROM players p
JOIN team_rosters tr ON p.player_id = tr.player_id
WHERE p.status = 'Retired'
    AND tr.role_status IN ('Active', 'Bench', 'Substitute')
GROUP BY p.player_id
ORDER BY last_contract_end DESC;