begin;
create table public.mpa_cancel_requests (
 id bigint generated always as identity primary key,
 ballot_id bigint not null unique,
 member text not null, election text not null,
 status text not null default 'pending' check(status in ('pending','approved','rejected')),
 created_at timestamptz not null default now(), decided_at timestamptz
);
alter table public.mpa_cancel_requests enable row level security;
revoke all on public.mpa_cancel_requests from public,anon,authenticated;
create function public.mpa_cancel_status(p_member text,p_election text) returns text language sql stable security definer set search_path='' as $$
 select coalesce((select r.status from public.mpa_cancel_requests r join public.ballots b on b.id=r.ballot_id where b.member=p_member and b.election=p_election),'')
$$;
create function public.mpa_cancel_request(p_member text,p_election text) returns boolean language plpgsql security definer set search_path='' as $$
declare b public.ballots%rowtype;
begin
 if now()>='2026-12-10T22:00:00-03:00'::timestamptz then raise exception 'Votação encerrada'; end if;
 select * into b from public.ballots where member=p_member and election=p_election for update;
 if not found then raise exception 'Voto inexistente'; end if;
 insert into public.mpa_cancel_requests(ballot_id,member,election) values(b.id,b.member,b.election) on conflict(ballot_id) do nothing;
 return true;
end $$;
create function public.mpa_cancel_list() returns setof public.mpa_cancel_requests language plpgsql security definer set search_path='' as $$
begin
 if not public.mpa_is_admin() then raise exception 'Acesso negado'; end if;
 return query select * from public.mpa_cancel_requests order by created_at desc;
end $$;
create function public.mpa_cancel_decide(p_id bigint,p_approve boolean) returns boolean language plpgsql security definer set search_path='' as $$
declare r public.mpa_cancel_requests%rowtype;
begin
 if not public.mpa_is_admin() then raise exception 'Acesso negado'; end if;
 if p_approve is null then raise exception 'Decisão inválida'; end if;
 if p_approve and now()>='2026-12-10T22:00:00-03:00'::timestamptz then raise exception 'Votação encerrada'; end if;
 select * into r from public.mpa_cancel_requests where id=p_id for update;
 if not found or r.status<>'pending' then raise exception 'Solicitação indisponível'; end if;
 if p_approve then delete from public.ballots where id=r.ballot_id; end if;
 update public.mpa_cancel_requests set status=case when p_approve then 'approved' else 'rejected' end,decided_at=now() where id=p_id;
 return true;
end $$;
revoke all on function public.mpa_cancel_status(text,text),public.mpa_cancel_request(text,text),public.mpa_cancel_list(),public.mpa_cancel_decide(bigint,boolean) from public,anon,authenticated;
grant execute on function public.mpa_cancel_status(text,text),public.mpa_cancel_request(text,text) to anon;
grant execute on function public.mpa_cancel_list(),public.mpa_cancel_decide(bigint,boolean) to authenticated;
commit;
