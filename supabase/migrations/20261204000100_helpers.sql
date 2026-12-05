-- Project YBAB · Version 5.0 Family Cloud Edition
-- 0001: shared helpers (no extensions required; uses built-in gen_random_uuid() and sha256()).

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end $$;

-- Safe text → uuid cast (returns null instead of raising) — used by storage path policies.
create or replace function public.try_uuid(p text)
returns uuid language plpgsql immutable as $$
begin
  return p::uuid;
exception when others then
  return null;
end $$;
