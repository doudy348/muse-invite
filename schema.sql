-- Muse 邀请码流转站 · Supabase 初始化（无账号版）
-- 在 Supabase 项目的 SQL Editor 里整段运行一次即可。
-- 规则：关注任意一个社交账号后点确认即可领取；每个邀请码流转 30 次，
-- 每发放一次扣一次，满 30 自动移除；发放即计数，不追踪是否兑换。

create extension if not exists pgcrypto;

create table if not exists public.codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique check (char_length(code) between 4 and 128),
  remaining int not null default 30 check (remaining >= 0),
  created_at timestamptz not null default now()
);

create table if not exists public.issuances (
  id bigint generated always as identity primary key,
  code_text text not null,
  created_at timestamptz not null default now()
);

create table if not exists public.counters (
  key text primary key,
  value bigint not null default 0
);
insert into public.counters (key, value) values ('uploaded', 0)
  on conflict (key) do nothing;

create or replace function public.bump_uploaded()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  update public.counters set value = value + 1 where key = 'uploaded';
  return new;
end;
$$;
drop trigger if exists codes_bump_uploaded on public.codes;
create trigger codes_bump_uploaded
  after insert on public.codes
  for each row execute function public.bump_uploaded();

alter table public.codes enable row level security;
alter table public.issuances enable row level security;
alter table public.counters enable row level security;

-- codes：不开放直接查询（防止绕过领取流程批量抓码）；任何人可上传新码入池。
-- 无账号设计下上传是开放的，垃圾码可在 Supabase 后台 Table Editor 里手动删除。
drop policy if exists codes_insert_open on public.codes;
create policy codes_insert_open on public.codes
  for insert to anon, authenticated
  with check (remaining = 30 and char_length(code) between 4 and 128);

-- 池子列表：只给 id 与剩余次数，不暴露邀请码原文。
create or replace function public.pool_list()
returns table (id uuid, remaining int)
language sql stable security definer set search_path = public as $$
  select id, remaining from public.codes where remaining > 0 order by created_at desc;
$$;

create or replace function public.site_stats()
returns table (codes bigint, left_count bigint, issued bigint, uploaded bigint)
language sql stable security definer set search_path = public as $$
  select
    (select count(*) from public.codes where remaining > 0),
    (select coalesce(sum(remaining), 0) from public.codes where remaining > 0),
    (select count(*) from public.issuances),
    (select coalesce((select value from public.counters where key = 'uploaded'), 0));
$$;

-- 领取：发放即计数，扣一次；扣到 0 自动移除；返回邀请码原文。
create or replace function public.obtain_code(p_code_id uuid)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_code text;
  v_remaining int;
begin
  select code, remaining into v_code, v_remaining
    from public.codes where id = p_code_id for update;
  if not found or v_remaining <= 0 then
    raise exception '这个邀请码刚被领完或已移除，刷新看看';
  end if;
  update public.codes set remaining = remaining - 1 where id = p_code_id;
  insert into public.issuances (code_text) values (v_code);
  delete from public.codes where id = p_code_id and remaining <= 0;
  return v_code;
end;
$$;

grant execute on function public.pool_list() to anon, authenticated;
grant execute on function public.site_stats() to anon, authenticated;
grant execute on function public.obtain_code(uuid) to anon, authenticated;
