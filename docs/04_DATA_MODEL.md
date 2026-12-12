# MONOLITH — Data Model v6.0 (Postgres / Supabase)

ERD: `graphs/09_data_model_erd.mmd`. Zod schemas in `/packages/schemas` are the code-level source of truth; this doc mirrors them. Units stored in SI (kg, cm, ml, kcal). Every user-owned table has `user_id uuid` + RLS `auth.uid() = user_id` (LOCKED, from V5 §4.2; Stage-4 note "userId from day one" kept).

## Tables

| Table | Key fields | Notes |
|---|---|---|
| `profiles` | `id (=auth.users.id)`, `display_name`, `dob`, `sex`, `height_cm`, `units ('metric'\|'imperial')`, `experience ('beginner'\|'intermediate'\|'advanced')`, `days_per_week`, `goal`, `equipment jsonb`, `limitations text`, `weekly_mileage_km`, `checkins_mandatory bool default false`, `created_at` | `dob` required (age compliance) |
| `one_rep_maxes` | `user_id`, `exercise_id`, `kg`, `source ('tested'\|'estimated')`, `recorded_at` | Epley estimate when not tested |
| `exercises` | `id`, `name`, `pattern`, `primary_muscle`, `secondary_muscles[]`, `equipment`, `is_compound`, `contraindications[]` | Global catalogue (read-only to users) |
| `programs` | `id`, `user_id`, `name`, `goal`, `split`, `weeks (6)`, `status ('active'\|'archived')`, `version int`, `parent_version_id` | Refine creates a new version; undo = reactivate parent |
| `program_sessions` | `id`, `program_id`, `week`, `day_index`, `label ('Upper A'…)`, `is_deload` | Planned sessions |
| `prescriptions` | `id`, `program_session_id`, `block (1\|2\|3)`, `order`, `exercise_id`, `sets`, `reps_min`, `reps_max`, `load_kg`, `rpe_target`, `rest_s`, `source ('nsod'\|'refine')`, `reason text` | Every number traceable to NSOD |
| `workout_logs` | `id`, `user_id`, `program_session_id`, `started_at`, `ended_at`, `avg_rpe`, `total_volume_kg`, `notes`, `client_id uuid` | `client_id` for idempotent offline sync |
| `set_logs` | `id`, `workout_log_id`, `prescription_id`, `set_index`, `load_kg`, `reps`, `rpe`, `completed_at`, `client_id` | Device wins on conflict |
| `readiness_daily` | `user_id`, `date`, `hrv_sdnn_ms`, `rhr_bpm`, `sleep_total_min`, `sleep_deep_min`, `sleep_rem_min`, `rpe_trend`, `z_hrv`, `z_sleep`, `z_rpe`, `rf`, `deload_triggered bool` | Unique (user_id, date) |
| `health_samples` | `user_id`, `type`, `value`, `unit`, `start_at`, `end_at`, `hk_uuid` | Raw HealthKit samples needed by NSOD only (data minimisation) |
| `nutrition_targets` | `user_id`, `effective_from`, `kcal`, `protein_g`, `carbs_g`, `fat_g`, `reason` | Metabolic engine writes new rows |
| `food_logs` | `id`, `user_id`, `logged_at`, `source ('photo'\|'text'\|'manual')`, `items jsonb`, `kcal`, `protein_g`, `carbs_g`, `fat_g`, `ai_confidence`, `photo_path` | User-confirmed only |
| `nutrition_daily` (view) | `user_id`, `date`, sums, `within_10pct bool` | Feeds heatmap |
| `body_comp` | `id`, `user_id`, `measured_at`, `modality ('ai_photo'\|'scan'\|'manual')`, `bf_pct_raw`, `bf_pct_smoothed`, `weight_kg`, `lean_mass_kg`, `confidence`, `notes` | Scans are anchors |
| `media` | `id`, `user_id`, `kind ('bodycomp_front'\|'side'\|'back'\|'goal'\|'food')`, `storage_path`, `created_at` | Private bucket `user_media` |
| `checkins` | `id`, `user_id`, `due_at`, `status ('due'\|'deferred'\|'submitted'\|'missed')`, `deferred_until`, `body_comp_id` | Drives the lock (F-15) |
| `refine_requests` | `id`, `user_id`, `program_id`, `text`, `intent jsonb`, `applied_version_id`, `created_at` | Audit trail of AI classification |
| `ai_calls` | `id`, `user_id`, `feature`, `model`, `input_tokens`, `output_tokens`, `cost_usd`, `latency_ms`, `status` | Cost model + abuse detection |
| `subscriptions` | `user_id`, `product_id`, `status`, `expires_at` | v1 paywall (StoreKit 2 server notifications) |

## Retention & deletion
- Delete account → hard-delete all rows + storage objects within 30 days (Cron job), immediate soft-lock.
- Export → JSON + photos zip via `/v1/export` (GDPR Art. 20).
- `health_samples` keep 400 days (z-score baselines need ≤ 60), then roll up to `readiness_daily`.

## RLS template
```sql
alter table <t> enable row level security;
create policy "own rows" on <t> for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);
```
CI runs an RLS test that a second user cannot read or write the first user's rows on **every** table (Gate 3).
