create table public.ballots (
 id bigint generated always as identity primary key,
 member text not null check (member in ('John Insist','Ministro','Minério','Murulher','Pedrada','Ultra-T')),
 election text not null check (election in ('tga','papito')),
 answers jsonb not null check (jsonb_typeof(answers) = 'object'),
 created_at timestamptz not null default now(),
 unique(member,election)
);
alter table public.ballots enable row level security;
revoke all on public.ballots from anon, authenticated;
grant select on public.ballots to anon;
grant insert(member,election,answers) on public.ballots to anon;
create policy "Read ballots" on public.ballots for select to anon using (true);
create policy "Submit ballots" on public.ballots for insert to anon with check (true);

-- Migração V3: bloqueia leitura direta e libera respostas pelo relógio do banco.
revoke select on public.ballots from anon, authenticated;
drop policy if exists "Read ballots" on public.ballots;
create or replace function public.revealed_ballots()
returns table(member text,election text,created_at timestamptz,answers jsonb)
language sql stable security definer set search_path = '' as $$
 select b.member,b.election,b.created_at,coalesce((select jsonb_object_agg(j.key,j.value) from jsonb_each(b.answers) j where case when b.election='tga' then now() >= '2026-12-10T22:00:00-03:00'::timestamptz when b.election='papito' then now() >= case j.key
 when 'melhor_denominacao_de_anta' then '2026-12-10T22:30:00-03:00'::timestamptz
 when 'vencedor_nos_mais_sinistros_nas_parties' then '2026-12-10T22:42:00-03:00'::timestamptz
 when 'pior_bullying' then '2026-12-10T22:54:00-03:00'::timestamptz
 when 'melhor_personagem_do_ea_fc26' then '2026-12-10T23:06:00-03:00'::timestamptz
 when 'melhor_momento_helldiver' then '2026-12-10T23:18:00-03:00'::timestamptz
 when 'melhor_momento_futebolistico' then '2026-12-10T23:30:00-03:00'::timestamptz
 when 'maior_autistada_do_john_insist' then '2026-12-10T23:42:00-03:00'::timestamptz
 when 'maior_viadagem_do_birelio' then '2026-12-10T23:54:00-03:00'::timestamptz
 when 'melhor_babaquice_do_ano' then '2026-12-11T00:06:00-03:00'::timestamptz
 when 'melhor_jogo_do_ano_sem_ser_gta_6' then '2026-12-11T00:18:00-03:00'::timestamptz
 when 'melhor_jogo_minerio_do_ano' then '2026-12-11T00:30:00-03:00'::timestamptz
 else 'infinity'::timestamptz end else false end),'{}'::jsonb) from public.ballots b order by b.created_at;
$$;
revoke all on function public.revealed_ballots() from public;
grant execute on function public.revealed_ballots() to anon;

-- V4: gabarito privado, publicação manual e bloqueio de votos tardios.
create table if not exists public.mpa_admins (user_id uuid primary key references auth.users(id));
create table if not exists public.mpa_tga_state (id integer primary key check(id=1), winners jsonb not null default '{}', published boolean not null default false);
insert into public.mpa_tga_state(id) values(1) on conflict do nothing;
alter table public.mpa_admins enable row level security;
alter table public.mpa_tga_state enable row level security;
revoke all on public.mpa_admins, public.mpa_tga_state from public, anon, authenticated;
create or replace function public.mpa_is_admin() returns boolean language sql stable security definer set search_path='' as $$ select exists(select 1 from public.mpa_admins where user_id=auth.uid()) $$;
create or replace function public.mpa_tga_get() returns jsonb language sql stable security definer set search_path='' as $$ select jsonb_build_object('published',published,'winners',case when published or public.mpa_is_admin() then winners else '{}'::jsonb end) from public.mpa_tga_state where id=1 $$;
create or replace function public.mpa_tga_save(p_winners jsonb,p_publish boolean) returns jsonb language plpgsql security definer set search_path='' as $$
declare catalog jsonb := '{"goty": ["007: First Light", "Control Resonant", "Grand Theft Auto VI", "Phantom Blade Zero", "Resident Evil Requiem", "The Legend of Zelda: Ocarina of Time"], "melhor_direcao_de_jogo": ["Control Resonant", "Grand Theft Auto VI", "Phantom Blade Zero", "Pragmata", "Resident Evil Requiem"], "melhor_narrativa": ["007 First Light", "Control Resonant", "Grand Theft Auto VI", "Resident Evil Requiem", "The Blood of Dawnwalker"], "melhor_direcao_de_arte": ["Control Resonant", "Grand Theft Auto VI", "Mouse PI for Hire", "Phantom Blade Zero", "The Legend of Zelda: Ocarina of Time"], "melhor_trilha_e_musica": ["Ace Combat 8", "Grand Theft Auto VI", "Mixtape", "Phantom Blade Zero", "The Legend of Zelda: Ocarina of Time"], "melhor_design_de_audio_e_som": ["Ace Combat 8", "Control Resonant", "Grand Theft Auto VI", "Resident Evil Requiem", "Star Wars Galactic Racer"], "melhor_performance": ["Angela Sant''albano (Grace)", "Liam McIntyre (Wolverine)", "Manni L. Perez (Lucia Caminos)", "Patrick Gibson (James Bond)", "Rahul Kohli (Arjun)"], "melhor_jogo_em_andamento": ["Arc Raiders", "Final Fantasy XIV", "Fortnite", "No Man''s Sky", "The Witcher 3: Wild Hunt"], "melhor_suporte_da_comunidade": ["Crimson Desert", "Helldivers 2", "No Man''s Sky", "The Witcher 3: Wild Hunt", "Warframe"], "melhor_jogo_indie": ["Big Walk", "Cairn", "Denshattack!", "Mewgenics", "Mina The Hollower"], "melhor_indie_de_estudio_debut": ["Dressmaker", "Esoteric Ebb", "Orbitals", "Replaced", "Silver Pines"], "melhor_jogo_de_acao": ["Ace Combat 8", "Gears of War: E-Day", "Onimusha: Way of the Sword", "Phantom Blade Zero", "Saros"], "melhor_jogo_de_acao_e_aventura": ["007 First Light", "Control Resonant", "Grand Theft Auto VI", "Pragmata", "Resident Evil Requiem", "The Legend of Zelda: Ocarina of Time"], "melhor_rpg": ["Final Fantasy Resonance", "Fire Emblem  Fortune''s Weave", "Monster Hunter Stories 3", "The Blood of Dawnwalker", "Trails In the Sky 2nd Chapter"], "melhor_jogo_de_luta": ["2XKO", "Avatar Legends", "Invincible VS", "Marvel Tokon", "My Hero Academia: All''s Justice"], "melhor_jogo_familia": ["Big Walk", "Lego Batman: Legacy of the Dark Knight", "Nintendo Switch Sports Resort", "Pokopia", "Yoshi and the Mysteriosu Book"], "melhor_jogo_de_esporte_corrida": ["FC 27", "Forza Horizon 6", "Nintendo Switch Sports Resort", "Screamer", "Star Wars Galactic Racer"], "melhor_jogo_multiplayer": ["Big Walk", "Call of Duty Modern Warfare 4", "Gears of War E-Day", "Marathon", "Meccha Chameleon", "Orbitals"], "melhor_adaptacao": ["Cyberpunk Edgerunners 2", "Fallout Season 2", "Mortal Kombat 2", "Resident Evil", "Super Mario Galaxy"], "melhor_criador_de_conteudo": ["Cdawg", "Cellbit", "iShowSpeed", "LilSimsie", "Ohnepixel"], "jogo_mais_aguardado": ["Fable", "Final Fantasy VII Revelation", "God of War Laufey", "Resident Evil Veronica", "The Witcher 4"]}'::jsonb; item record;
begin
 if not public.mpa_is_admin() then raise exception 'Acesso negado'; end if;
 if p_winners is null or jsonb_typeof(p_winners) <> 'object' or p_publish is null then raise exception 'Gabarito inválido'; end if;
 for item in select * from jsonb_each(p_winners) loop
 if not (catalog ? item.key) or not ((catalog -> item.key) @> jsonb_build_array(item.value)) then raise exception 'Indicação inválida'; end if;
 end loop;
 if p_publish and (select count(*) from jsonb_object_keys(p_winners)) <> 21 then raise exception 'Preencha todas as categorias'; end if;
 if p_publish and now() < '2026-12-10T22:00:00-03:00'::timestamptz then raise exception 'Publicação ainda indisponível'; end if;
 update public.mpa_tga_state set winners=p_winners,published=p_publish where id=1;
 return public.mpa_tga_get();
end $$;
revoke all on function public.mpa_is_admin(), public.mpa_tga_get(), public.mpa_tga_save(jsonb,boolean) from public, anon, authenticated;
grant execute on function public.mpa_tga_get() to anon, authenticated;
grant execute on function public.mpa_is_admin(), public.mpa_tga_save(jsonb,boolean) to authenticated;
drop policy if exists "Submit ballots" on public.ballots;
create policy "Submit ballots" on public.ballots for insert to anon with check (now() < '2026-12-10T22:00:00-03:00'::timestamptz);
