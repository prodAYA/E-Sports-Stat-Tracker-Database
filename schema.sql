CREATE DATABASE IF NOT EXISTS esports_stat_tracker;
USE esports_stat_tracker;

-- attributes and tables in this database are inspired by Rainbow Six Siege stats

CREATE TABLE if NOT EXISTS teams (
    team_id           INT AUTO_INCREMENT PRIMARY KEY,
    team_name         VARCHAR(255) NOT NULL UNIQUE,
    region            ENUM('Europe', 'North America', 'South America', 'Asia-Pacific', 'Middle East') NOT NULL,
    date_founded      DATE NOT NULL,
    status ENUM('Active', 'Disbanded') NOT NULL DEFAULT 'Active',
    country_of_origin VARCHAR(255) NOT NULL
);

CREATE TABLE if NOT EXISTS players (
    player_id      INT AUTO_INCREMENT PRIMARY KEY,
    in_game_name   VARCHAR(255) NOT NULL UNIQUE,
    real_name      VARCHAR(255) NOT NULL,
    nationality    VARCHAR(255) NOT NULL,
    dob            DATE NOT NULL,
    player_rating  DECIMAL(4, 2) NOT NULL DEFAULT 1.00,
    matches_played INT NOT NULL DEFAULT 0,
    status ENUM('Active', 'Retired') NOT NULL DEFAULT 'Active',
    CHECK (player_rating >= 0.00)
);

CREATE TABLE if NOT EXISTS team_rosters (
    roster_id   INT AUTO_INCREMENT PRIMARY KEY,
    team_id     INT NOT NULL,
    player_id   INT NOT NULL,
    join_date   DATE NOT NULL,
    leave_date  DATE,
    role_status ENUM('Active', 'Bench', 'Coach', 'Substitute') NOT NULL DEFAULT 'Active',
    FOREIGN KEY (team_id) REFERENCES teams (team_id) ON DELETE CASCADE,
    FOREIGN KEY (player_id) REFERENCES players (player_id) ON DELETE CASCADE,
    CHECK (leave_date IS NULL OR leave_date >= join_date)
);

CREATE TABLE if NOT EXISTS tournaments (
    tournament_id   INT AUTO_INCREMENT PRIMARY KEY,
    tournament_name VARCHAR(255) NOT NULL,
    tier            ENUM('Six Invitational', 'Major', 'Regional League', 'Minor') NOT NULL,
    location        VARCHAR(255) NOT NULL,
    start_date      DATE NOT NULL,
    end_date        DATE NOT NULL,
    prize_pool      DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    status          ENUM('Upcoming', 'Ongoing', 'Completed') NOT NULL DEFAULT 'Upcoming',
    UNIQUE (tournament_name, start_date),
    CHECK (end_date >= start_date)
);


CREATE TABLE if NOT EXISTS tournament_standings (
    standing_id      INT AUTO_INCREMENT PRIMARY KEY,
    tournament_id    INT NOT NULL,
    team_id          INT NOT NULL,
    final_placement  INT NOT NULL,
    winnings         DECIMAL(12, 2) NOT NULL DEFAULT 0.00,
    si_points_earned INT NOT NULL DEFAULT 0,    -- think of SI Points as league points in a season
    FOREIGN KEY (tournament_id) REFERENCES tournaments (tournament_id) ON DELETE CASCADE,
    FOREIGN KEY (team_id) REFERENCES teams (team_id),
    UNIQUE (tournament_id, team_id),
    CHECK (final_placement >= 1)
);

CREATE TABLE if NOT EXISTS matches (
    match_id        INT AUTO_INCREMENT PRIMARY KEY,
    tournament_id   INT NOT NULL,
    winning_team_id INT,
    team_a_id       INT NOT NULL,
    team_b_id       INT NOT NULL,
    match_date      DATETIME NOT NULL,
    stage           ENUM('Group Stage', 'Play-In', 'Quarterfinal', 'Semifinal', 'Grand Final') NOT NULL,
    best_of         ENUM('BO1', 'BO3', 'BO5') NOT NULL DEFAULT 'BO3',   -- Matches are mostly played in 'Best Of' formats
    status          ENUM('Scheduled', 'Live', 'Completed') NOT NULL DEFAULT 'Scheduled',
    FOREIGN KEY (tournament_id) REFERENCES tournaments (tournament_id) ON DELETE CASCADE,
    FOREIGN KEY (winning_team_id) REFERENCES teams (team_id),
    FOREIGN KEY (team_a_id) REFERENCES teams (team_id),
    FOREIGN KEY (team_b_id) REFERENCES teams (team_id),
    CHECK (team_a_id <> team_b_id),
    CHECK (winning_team_id IS NULL OR winning_team_id = team_a_id OR winning_team_id = team_b_id)
);

CREATE TABLE if NOT EXISTS team_match_stats (
    team_stat_id       INT AUTO_INCREMENT PRIMARY KEY,
    team_id            INT NOT NULL,
    match_id           INT NOT NULL,
    rounds_won         INT NOT NULL DEFAULT 0,
    rounds_lost        INT NOT NULL DEFAULT 0,
    attack_rounds_won  INT NOT NULL DEFAULT 0,  -- Teams switch between Defense and Attack every set amount of rounds
    defense_rounds_won INT NOT NULL DEFAULT 0,
    FOREIGN KEY (team_id) REFERENCES teams (team_id),
    FOREIGN KEY (match_id) REFERENCES matches (match_id) ON DELETE CASCADE,
    UNIQUE (match_id, team_id),
    CHECK (attack_rounds_won + defense_rounds_won = rounds_won)
);

CREATE TABLE player_match_stats (
    player_stat_id INT AUTO_INCREMENT PRIMARY KEY,
    player_id      INT NOT NULL,
    match_id       INT NOT NULL,
    kills          INT NOT NULL DEFAULT 0,
    deaths         INT NOT NULL DEFAULT 0,
    assists        INT NOT NULL DEFAULT 0,
    plants         INT NOT NULL DEFAULT 0,  -- "planting" is crucial in a game for attacking teams
    defuses        INT NOT NULL DEFAULT 0,  -- "defusing" is what the defending team needs to do counter a "plant"
    FOREIGN KEY (player_id) REFERENCES players (player_id),
    FOREIGN KEY (match_id) REFERENCES matches (match_id) ON DELETE CASCADE,
    UNIQUE (match_id, player_id)
);