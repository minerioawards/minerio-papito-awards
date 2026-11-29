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
