# Supabase

Migrations, RLS policies, seed data and RLS tests live here (docs/04_DATA_MODEL.md).
The staging project is created in T0.6; `supabase link` then `supabase db push`.
Every user table must ship with the "own rows" RLS policy and a cross-user test (Gate 3).
