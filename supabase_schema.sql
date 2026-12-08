-- GAIABIT PM：Supabase schema
-- 請在 Supabase Dashboard > SQL Editor 執行本檔。
-- 管理者需先在 Authentication > Users 建立帳號，再將相同 Email 加入 pm_admin_allowlist。

create extension if not exists pgcrypto;

create table if not exists public.pm_admin_allowlist (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  created_at timestamptz not null default now()
);

create table if not exists public.pm_tasks (
  id uuid primary key default gen_random_uuid(),
  title text not null check (char_length(title) between 1 and 140),
  description text not null default '',
  category text not null default '未分類',
  owner text not null default '',
  priority text not null default 'medium' check (priority in ('low','medium','high')),
  status text not null default 'todo' check (status in ('todo','in_progress','done','blocked')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_pm_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.pm_admin_allowlist a
    where a.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_pm_admin() from public;
grant execute on function public.is_pm_admin() to anon, authenticated;

alter table public.pm_admin_allowlist enable row level security;
alter table public.pm_tasks enable row level security;

-- 白名單不允許一般使用者讀寫；管理者可檢視。
drop policy if exists "pm_admin_allowlist_select_admin" on public.pm_admin_allowlist;
create policy "pm_admin_allowlist_select_admin"
on public.pm_admin_allowlist for select to authenticated
using ((select public.is_pm_admin()));

-- 公開訪客可讀取任務；只有白名單管理者可新增、修改、刪除。
drop policy if exists "pm_tasks_public_read" on public.pm_tasks;
create policy "pm_tasks_public_read"
on public.pm_tasks for select to anon, authenticated
using (true);

drop policy if exists "pm_tasks_admin_insert" on public.pm_tasks;
create policy "pm_tasks_admin_insert"
on public.pm_tasks for insert to authenticated
with check ((select public.is_pm_admin()));

drop policy if exists "pm_tasks_admin_update" on public.pm_tasks;
create policy "pm_tasks_admin_update"
on public.pm_tasks for update to authenticated
using ((select public.is_pm_admin()))
with check ((select public.is_pm_admin()));

drop policy if exists "pm_tasks_admin_delete" on public.pm_tasks;
create policy "pm_tasks_admin_delete"
on public.pm_tasks for delete to authenticated
using ((select public.is_pm_admin()));

grant select on public.pm_tasks to anon, authenticated;
grant insert, update, delete on public.pm_tasks to authenticated;
grant select on public.pm_admin_allowlist to authenticated;

-- 更新時間自動維護
create or replace function public.pm_set_updated_at()
returns trigger language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists pm_tasks_updated_at on public.pm_tasks;
create trigger pm_tasks_updated_at
before update on public.pm_tasks
for each row execute function public.pm_set_updated_at();

-- 初始示範任務（可自行修改或刪除）
insert into public.pm_tasks (title, description, category, owner, priority, status)
select v.title, v.description, v.category, v.owner, v.priority, v.status
from (values
 ('完成網站首頁與公開進度頁','建立專案入口、進度摘要與任務列表。','網站','產品團隊','high','in_progress'),
 ('建立 Supabase 資料表與權限政策','設定任務資料表、管理者白名單及 RLS。','資料庫','開發團隊','high','todo'),
 ('完成管理者任務維護功能','管理者登入後可新增、修改及刪除任務。','管理功能','開發團隊','medium','todo'),
 ('設定 GitHub 與 Vercel 部署','整理程式碼版本管理及正式環境部署流程。','部署','開發團隊','low','done')
) as v(title, description, category, owner, priority, status)
where not exists (select 1 from public.pm_tasks);

-- 管理者白名單範例（請先建立 Auth 使用者，並將下方值換成真實 Email）
-- insert into public.pm_admin_allowlist (user_id, email)
-- select id, email from auth.users where lower(email) = lower('admin@example.com')
-- on conflict (user_id) do nothing;
