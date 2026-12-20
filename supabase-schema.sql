-- ============================================================
-- 🐹 황금 두더지 (Golden Mole) — Supabase 스키마
--    Supabase Dashboard → SQL Editor 에 통째로 붙여넣고 한 번 실행하세요.
--    여러 번 실행해도 안전하도록(idempotent) 작성했습니다.
--
--    만드는 것
--      1) profiles        — auth.users 와 1:1 공개 프로필 (닉네임·이메일). 가입 시 자동 생성
--      2) player_progress — 계정별 클라우드 진행도 (프로필 JSON 전체 + 요약 컬럼)
--      3) scores          — 주간 랭킹(kind='weekly') + 스테이지 랭킹(kind='stage')
--      4) RLS 정책        — 내 진행도는 본인만, 랭킹은 공개 읽기 / 본인·게스트만 쓰기
--      5) weekly_leaderboard 뷰 — 주간 랭킹 바로 조회
-- ============================================================

-- 0) 공통: updated_at 자동 갱신 트리거 함수
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end $$;

-- ------------------------------------------------------------
-- 1) profiles — auth.users 와 1:1 프로필
-- ------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  nickname   text not null default '나' check (char_length(nickname) between 1 and 24),
  email      text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 회원가입(auth.users insert) 시 profiles 행 자동 생성
-- 닉네임 우선순위: 가입 메타데이터 nickname → 이메일 앞부분 → '나'
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, nickname, email)
  values (
    new.id,
    coalesce(
      nullif(left(trim(new.raw_user_meta_data->>'nickname'), 24), ''),
      nullif(split_part(coalesce(new.email, ''), '@', 1), ''),
      '나'
    ),
    new.email
  )
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch
  before update on public.profiles
  for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- 2) player_progress — 계정별 클라우드 진행도
--    data(JSONB): 게임 프로필 전체
--      { hearts, heartUpdatedAt, stages:{idx:{stars,bestScore,clears,plays}}, weekly, totalGold,
--        bestScore, unlockedStage, lastStage, totalClears, friendship, stats, daily, achievements,
--        nickname, selectedStage, version }
-- ------------------------------------------------------------
create table if not exists public.player_progress (
  user_id    uuid primary key references auth.users(id) on delete cascade,
  nickname   text not null default '나' check (char_length(nickname) between 1 and 24),
  total_gold integer not null default 0 check (total_gold >= 0),
  best_score integer not null default 0 check (best_score >= 0),
  hearts     smallint not null default 5 check (hearts between 0 and 5),
  data       jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

drop trigger if exists player_progress_touch on public.player_progress;
create trigger player_progress_touch
  before update on public.player_progress
  for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- 3) scores — 주간 랭킹 + 스테이지 랭킹
--    · kind='weekly' : scope_key = 주차 키(월요일 YYYY-MM-DD), week_key = 같은 값,
--                      score = 이번 주 누적 점수, best_score = 주간 최고 한 판 점수,
--                      stage = 최고 도달 스테이지(메타데이터)
--    · kind='stage'  : scope_key = 'stage:<스테이지 인덱스>', stage = 인덱스,
--                      score = 그 스테이지 최고 점수
--    · unique (kind, scope_key, nickname) 로 on_conflict 업서트
--      (로그인 사용자는 user_id, 게스트는 user_id = null)
-- ------------------------------------------------------------
create table if not exists public.scores (
  id         bigserial primary key,
  user_id    uuid references auth.users(id) on delete set null,
  nickname   text not null check (char_length(nickname) between 1 and 24),
  kind       text not null default 'weekly' check (kind in ('weekly', 'stage')),
  scope_key  text not null,
  week_key   text not null default '',
  stage      integer not null default 0 check (stage >= 0),
  score      integer not null default 0 check (score >= 0),
  best_score integer not null default 0 check (best_score >= 0),
  updated_at timestamptz not null default now(),
  constraint scores_kind_scope_nick_key unique (kind, scope_key, nickname)
);

create index if not exists scores_weekly_idx on public.scores (kind, week_key, score desc);
create index if not exists scores_stage_idx  on public.scores (kind, scope_key, score desc);
create index if not exists scores_user_idx   on public.scores (user_id);

drop trigger if exists scores_touch on public.scores;
create trigger scores_touch
  before update on public.scores
  for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- 4) Row Level Security
-- ------------------------------------------------------------
alter table public.profiles        enable row level security;
alter table public.player_progress enable row level security;
alter table public.scores          enable row level security;

-- 4-1) profiles: 로그인한 본인 행만 읽기/쓰기
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated using (auth.uid() = id);

drop policy if exists profiles_insert_own on public.profiles;
create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (auth.uid() = id);

drop policy if exists profiles_update_own on public.profiles;
create policy profiles_update_own on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

-- 4-2) player_progress: 로그인한 본인 행만 CRUD
drop policy if exists player_progress_select_own on public.player_progress;
create policy player_progress_select_own on public.player_progress
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists player_progress_insert_own on public.player_progress;
create policy player_progress_insert_own on public.player_progress
  for insert to authenticated with check (auth.uid() = user_id);

drop policy if exists player_progress_update_own on public.player_progress;
create policy player_progress_update_own on public.player_progress
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists player_progress_delete_own on public.player_progress;
create policy player_progress_delete_own on public.player_progress
  for delete to authenticated using (auth.uid() = user_id);

-- 4-3) scores: 랭킹은 누구나 읽기, 쓰기는 로그인 본인 또는 게스트(user_id null)만
drop policy if exists scores_select_all on public.scores;
create policy scores_select_all on public.scores
  for select to anon, authenticated using (true);

drop policy if exists scores_insert on public.scores;
create policy scores_insert on public.scores
  for insert to anon, authenticated
  with check (user_id is null or user_id = auth.uid());

drop policy if exists scores_update on public.scores;
create policy scores_update on public.scores
  for update to anon, authenticated
  using (user_id is null or user_id = auth.uid())
  with check (user_id is null or user_id = auth.uid());

drop policy if exists scores_delete_own on public.scores;
create policy scores_delete_own on public.scores
  for delete to authenticated using (user_id = auth.uid());

-- ------------------------------------------------------------
-- 5) 권한 (RLS 와 함께 명시적으로 보강)
-- ------------------------------------------------------------
grant usage on schema public to anon, authenticated;

grant select on public.scores to anon, authenticated;
grant insert, update on public.scores to anon;
grant insert, update, delete on public.scores to authenticated;
grant usage, select on sequence public.scores_id_seq to anon, authenticated;

grant select, insert, update, delete on public.profiles to authenticated;
grant select, insert, update, delete on public.player_progress to authenticated;

-- ------------------------------------------------------------
-- 6) 주간 랭킹 조회 뷰 — SQL Editor / 대시보드에서 바로 확인
--    (게임 클라이언트는 /rest/v1/scores?kind=eq.weekly&week_key=eq.<키> 로 조회)
-- ------------------------------------------------------------
create or replace view public.weekly_leaderboard as
select
  s.week_key,
  s.nickname,
  s.score,
  s.best_score,
  s.stage,
  s.user_id,
  s.updated_at,
  rank() over (partition by s.week_key order by s.score desc) as rank
from public.scores s
where s.kind = 'weekly';

grant select on public.weekly_leaderboard to anon, authenticated;

-- ------------------------------------------------------------
-- 참고
--  · 게스트(비로그인) 점수는 user_id is null 로 쌓입니다. 공개 캐주얼 랭킹용 프로토타입 정책이며,
--    악용 방지 강화가 필요하면 점수 제출을 Edge Function 으로 옮기고 anon insert/update 권한을 회수하세요.
--  · 이메일 인증을 끄려면 Authentication → Providers → Email → Confirm email 를 조정하세요.
--    (켜 둔 경우 회원가입 직후 인증 메일을 눌러야 로그인할 수 있고, 게임은 그 안내를 표시합니다.)
--  · Google 로그인: Authentication → Providers → Google 활성화 +
--    Authentication → URL Configuration → Redirect URLs 에
--    https://ryanlee1973-mole.github.io/New-repository/ 추가.
-- ============================================================
