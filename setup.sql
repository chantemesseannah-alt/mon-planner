-- À coller une seule fois dans Supabase : SQL Editor > New query > Run.
-- Crée l'endroit où ton planner est sauvegardé.

create table if not exists planner_state (
  code text primary key,
  data jsonb not null,
  at bigint not null,
  updated_at timestamptz default now()
);

-- Personne ne peut lire la table directement...
alter table planner_state enable row level security;

-- ...seulement à travers ces deux fonctions, et uniquement avec le bon code secret.
create or replace function get_state(p_code text)
returns jsonb language sql security definer set search_path = public as $$
  select jsonb_build_object('data', data, 'at', at)
  from planner_state where code = p_code and length(p_code) >= 16;
$$;

create or replace function set_state(p_code text, p_data jsonb, p_at bigint)
returns void language plpgsql security definer set search_path = public as $$
begin
  if length(p_code) < 16 then raise exception 'code trop court'; end if;
  insert into planner_state (code, data, at) values (p_code, p_data, p_at)
  on conflict (code) do update set data = excluded.data, at = excluded.at, updated_at = now()
  where planner_state.at <= excluded.at;
end $$;

grant execute on function get_state(text) to anon;
grant execute on function set_state(text, jsonb, bigint) to anon;
