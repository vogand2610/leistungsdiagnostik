-- Beendete Trainings der Spielerinnen
--
-- Die Spielerin verschluesselt jeden Eintrag im Browser mit dem Schluessel aus ihrem Code. Nur Geraete
-- des Trainerteams kennen den Code (er steht im verschluesselten Mannschaftsdokument) und koennen ihn lesen.
-- Eigene Tabelle statt Mannschaftsdokument, damit ein Training keine Konflikte mit offenen Aenderungen
-- der Trainer ausloest. Je Zugangscode bleiben die letzten 50 Trainings gespeichert.

create table public.player_trainings (
  lookup text not null check (lookup ~ '^[0-9a-f]{64}$'),
  id text not null check (id ~ '^[a-z0-9]{8,40}$'),
  team_id text not null references public.teams on delete cascade,
  data jsonb not null,
  created_at timestamptz not null default clock_timestamp(),
  primary key (lookup, id)
);
create index player_trainings_team on public.player_trainings (team_id, created_at);
alter table public.player_trainings enable row level security;
create policy "Mitglieder lesen" on public.player_trainings for select to authenticated
  using (public.team_role(team_id) is not null);
create policy "Mitglieder loeschen" on public.player_trainings for delete to authenticated
  using (public.team_role(team_id) is not null);
revoke all on public.player_trainings from anon, authenticated;
grant select, delete on public.player_trainings to authenticated;

-- Abgabe durch die Spielerin ohne Anmeldung: nur mit exaktem Lookup einer bestehenden Freigabe.
-- Dieselbe id darf mehrfach kommen (erneuter Versuch nach Funkloch) und zaehlt nur einmal.
create or replace function public.submit_player_training(p_lookup text, p_id text, p_data jsonb) returns boolean
language plpgsql security definer set search_path = '' as $$
declare
  t text;
begin
  if octet_length(p_data::text) > 20000 then
    raise exception 'Eintrag zu gross';
  end if;
  select team_id into t from public.player_shares where lookup = p_lookup;
  if not found then
    return false;
  end if;
  insert into public.player_trainings (lookup, id, team_id, data) values (p_lookup, p_id, t, p_data)
    on conflict (lookup, id) do nothing;
  delete from public.player_trainings where lookup = p_lookup and id in (
    select x.id from public.player_trainings x where x.lookup = p_lookup
      order by x.created_at desc, x.id desc offset 50);
  return true;
end $$;

revoke execute on function public.submit_player_training from public, anon, authenticated;
grant execute on function public.submit_player_training to anon, authenticated;
