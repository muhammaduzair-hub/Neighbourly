-- Neighbourly: the API can only add names to the list of muted people through this key,
-- the same one user_blocks has.
alter table public.user_mutes drop constraint user_mutes_muted_id_fkey;
alter table public.user_mutes add constraint user_mutes_muted_id_fkey
  foreign key (muted_id) references public.user_profiles (user_id) on delete cascade;
