-- The Ansley Machine public site: meeting requests
create table if not exists public.site_meeting_requests (
  id uuid primary key default gen_random_uuid(),
  created_at timestamptz not null default now(),
  full_name text not null,
  email text not null,
  phone text not null,
  topic text not null,
  status text not null default 'pending',
  owner_note text
);
alter table public.site_meeting_requests enable row level security;

create or replace function public.site_request_meeting(p_full_name text, p_email text, p_phone text, p_topic text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if length(trim(p_full_name)) < 2 or length(trim(p_full_name)) > 120 then raise exception 'Please enter your full name.'; end if;
  if p_email !~ '^[^@[:space:]]+@[^@[:space:]]+[.][^@[:space:]]+$' then raise exception 'Please enter a valid email address.'; end if;
  if length(trim(p_phone)) < 7 or length(trim(p_phone)) > 40 then raise exception 'Please enter your phone number.'; end if;
  if length(trim(p_topic)) < 5 or length(trim(p_topic)) > 2000 then raise exception 'Please say what the meeting is about.'; end if;
  insert into public.site_meeting_requests(full_name,email,phone,topic)
  values (trim(p_full_name), lower(trim(p_email)), trim(p_phone), trim(p_topic));
end $$;

create or replace function public.ahl_list_meeting_requests(p_username text, p_hash text)
returns setof public.site_meeting_requests
language plpgsql
security definer
set search_path = public
as $$
declare v_ok boolean;
begin
  begin
    select coalesce(bool_or(role = 'owner'), false) into v_ok from ahl_verify_login(p_username, p_hash);
  exception when others then v_ok := false;
  end;
  if not v_ok then raise exception 'Not authorized.'; end if;
  return query select * from public.site_meeting_requests order by created_at desc;
end $$;

create or replace function public.ahl_set_meeting_request(p_username text, p_hash text, p_id uuid, p_status text, p_note text default null)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare v_ok boolean;
begin
  begin
    select coalesce(bool_or(role = 'owner'), false) into v_ok from ahl_verify_login(p_username, p_hash);
  exception when others then v_ok := false;
  end;
  if not v_ok then raise exception 'Not authorized.'; end if;
  if p_status not in ('approved','declined','archived') then raise exception 'Bad status.'; end if;
  update public.site_meeting_requests set status = p_status, owner_note = p_note where id = p_id;
end $$;
