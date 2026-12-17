CREATE TABLE tasks (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    category TEXT NOT NULL,
    priority TEXT NOT NULL CHECK (priority IN ('low','medium','high')),
    status TEXT NOT NULL CHECK (status IN ('available','in_progress','completed','cancelled')),
    deadline_at TEXT,
    deadline_game_year INTEGER CHECK (deadline_game_year IS NULL OR (deadline_game_year >= 1)),
    deadline_game_season INTEGER CHECK (deadline_game_season IS NULL OR (deadline_game_season BETWEEN 0 AND 3)),
    deadline_game_day INTEGER CHECK (deadline_game_day IS NULL OR (deadline_game_day BETWEEN 1 AND 28)),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    completed_at TEXT,
    cancelled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL)),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK ((deadline_game_year IS NULL) = (deadline_game_season IS NULL) AND (deadline_game_year IS NULL) = (deadline_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at)),
    CHECK (deadline_at IS NULL OR (length(deadline_at) = 20 AND deadline_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', deadline_at, '+0 seconds') = deadline_at))
) STRICT;

CREATE TABLE task_assignees (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    assigned_by_user_id INTEGER,
    assigned_at TEXT NOT NULL,
    removed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (assigned_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (assigned_at IS NULL OR (length(assigned_at) = 20 AND assigned_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') = assigned_at)),
    CHECK (removed_at IS NULL OR (length(removed_at) = 20 AND removed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') = removed_at))
) STRICT;

CREATE TABLE task_requirements (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    requirement_type TEXT NOT NULL CHECK (requirement_type IN ('item','money','quantity','custom')),
    game_item_id TEXT,
    description TEXT NOT NULL,
    target_quantity INTEGER NOT NULL CHECK (target_quantity > 0),
    tracking_mode TEXT NOT NULL CHECK (tracking_mode IN ('manual','automatic')),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (requirement_type <> 'item' OR game_item_id IS NOT NULL),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE task_requirement_progress (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    requirement_id INTEGER NOT NULL,
    observed_quantity INTEGER NOT NULL CHECK (observed_quantity >= 0),
    source_type TEXT NOT NULL CHECK (source_type IN ('manual','game_observation','resource_scan')),
    updated_by_user_id INTEGER,
    observed_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,requirement_id) REFERENCES task_requirements(farm_id,id),
    FOREIGN KEY (updated_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (observed_at IS NULL OR (length(observed_at) = 20 AND observed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', observed_at, '+0 seconds') = observed_at))
) STRICT;

CREATE TABLE task_history (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    task_id INTEGER NOT NULL,
    actor_user_id INTEGER,
    action_type TEXT NOT NULL,
    details_json TEXT CHECK (details_json IS NULL OR (json_valid(details_json))),
    details_version INTEGER NOT NULL CHECK (details_version > 0),
    occurred_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    FOREIGN KEY (actor_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (occurred_at IS NULL OR (length(occurred_at) = 20 AND occurred_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', occurred_at, '+0 seconds') = occurred_at))
) STRICT;

CREATE TABLE crop_plans (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    created_by_user_id INTEGER NOT NULL,
    title TEXT NOT NULL,
    description TEXT,
    target_game_year INTEGER NOT NULL CHECK (target_game_year >= 1),
    target_game_season INTEGER NOT NULL CHECK (target_game_season BETWEEN 0 AND 3),
    visibility TEXT NOT NULL CHECK (visibility IN ('private','shared')),
    status TEXT NOT NULL CHECK (status IN ('draft','planned','in_progress','completed','cancelled')),
    budget INTEGER CHECK (budget IS NULL OR (budget >= 0)),
    source_plan_id INTEGER,
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    completed_at TEXT,
    cancelled_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (created_by_user_id) REFERENCES discord_users(id),
    FOREIGN KEY (farm_id,source_plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK ((status = 'completed') = (completed_at IS NOT NULL)),
    CHECK ((status = 'cancelled') = (cancelled_at IS NOT NULL)),
    CHECK (source_plan_id IS NULL OR source_plan_id <> id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at)),
    CHECK (completed_at IS NULL OR (length(completed_at) = 20 AND completed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', completed_at, '+0 seconds') = completed_at)),
    CHECK (cancelled_at IS NULL OR (length(cancelled_at) = 20 AND cancelled_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', cancelled_at, '+0 seconds') = cancelled_at))
) STRICT;

CREATE TABLE crop_plan_items (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    seed_item_id TEXT NOT NULL,
    harvest_item_id TEXT NOT NULL,
    seed_quantity INTEGER NOT NULL CHECK (seed_quantity > 0),
    planting_game_year INTEGER NOT NULL CHECK (planting_game_year >= 1),
    planting_game_season INTEGER NOT NULL CHECK (planting_game_season BETWEEN 0 AND 3),
    planting_game_day INTEGER NOT NULL CHECK (planting_game_day BETWEEN 1 AND 28),
    growing_area TEXT NOT NULL,
    fertilizer_item_id TEXT,
    processing_type TEXT NOT NULL,
    parameters_json TEXT CHECK (parameters_json IS NULL OR (json_valid(parameters_json))),
    created_at TEXT NOT NULL,
    updated_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (plan_id,id),
    CHECK ((planting_game_year IS NULL) = (planting_game_season IS NULL) AND (planting_game_year IS NULL) = (planting_game_day IS NULL)),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at)),
    CHECK (updated_at IS NULL OR (length(updated_at) = 20 AND updated_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', updated_at, '+0 seconds') = updated_at))
) STRICT;

CREATE TABLE crop_plan_assignees (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    player_id INTEGER NOT NULL,
    assigned_by_user_id INTEGER,
    assigned_at TEXT NOT NULL,
    removed_at TEXT,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    FOREIGN KEY (farm_id,player_id) REFERENCES players(farm_id,id),
    FOREIGN KEY (assigned_by_user_id) REFERENCES discord_users(id),
    UNIQUE (farm_id,id),
    CHECK (assigned_at IS NULL OR (length(assigned_at) = 20 AND assigned_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', assigned_at, '+0 seconds') = assigned_at)),
    CHECK (removed_at IS NULL OR (length(removed_at) = 20 AND removed_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', removed_at, '+0 seconds') = removed_at))
) STRICT;

CREATE TABLE crop_plan_simulations (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    calculation_version TEXT NOT NULL,
    game_version TEXT NOT NULL,
    input_hash TEXT NOT NULL,
    input_json TEXT NOT NULL CHECK (json_valid(input_json)),
    assumptions_json TEXT NOT NULL CHECK (json_valid(assumptions_json)),
    result_json TEXT NOT NULL CHECK (json_valid(result_json)),
    estimated_cost INTEGER NOT NULL CHECK (estimated_cost >= 0),
    estimated_revenue INTEGER NOT NULL CHECK (estimated_revenue >= 0),
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    UNIQUE (farm_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE TABLE crop_plan_tasks (
    id INTEGER PRIMARY KEY,
    farm_id INTEGER NOT NULL,
    plan_id INTEGER NOT NULL,
    plan_item_id INTEGER,
    task_id INTEGER NOT NULL,
    generation_key TEXT NOT NULL,
    created_at TEXT NOT NULL,
    FOREIGN KEY (farm_id) REFERENCES farms(id),
    FOREIGN KEY (farm_id,plan_id) REFERENCES crop_plans(farm_id,id),
    FOREIGN KEY (farm_id,plan_item_id) REFERENCES crop_plan_items(farm_id,id),
    FOREIGN KEY (farm_id,task_id) REFERENCES tasks(farm_id,id),
    UNIQUE (farm_id,id),
    UNIQUE (plan_id,generation_key),
    FOREIGN KEY (plan_id,plan_item_id) REFERENCES crop_plan_items(plan_id,id),
    CHECK (created_at IS NULL OR (length(created_at) = 20 AND created_at GLOB '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]T[0-9][0-9]:[0-9][0-9]:[0-9][0-9]Z' AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') IS NOT NULL AND strftime('%Y-%m-%dT%H:%M:%SZ', created_at, '+0 seconds') = created_at))
) STRICT;

CREATE UNIQUE INDEX uq_task_assignees_9 ON task_assignees(task_id,player_id) WHERE removed_at IS NULL;

CREATE UNIQUE INDEX uq_crop_plan_assignees_10 ON crop_plan_assignees(plan_id,player_id) WHERE removed_at IS NULL;

CREATE INDEX ix_tasks_query ON tasks(farm_id,status);
