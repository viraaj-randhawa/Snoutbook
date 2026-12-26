-- A deleted account's dogs stay, without their owner's name and without their pin
-- (tg_dog_pin). The words for their place stayed too, and a street dog's name its spot:
-- "Mandi House", where the pin was. Now only the town is left. The neighbourhood can't be
-- known here: the phone's map names places, the database doesn't. A dog with one name and no
-- city beside it is left without words: that name may be a town ("Pushkar") or the spot.
--
-- And `city` is only a town when the phone named the place. A place that was searched for is
-- saved as typed, all of it after the first comma as the city ("Babar Road, Mandi House, New
-- Delhi", or "Rose Villa"), so such a dog keeps nothing, nor does an older one that doesn't
-- say. Moved by hand later, a searched place counts as pinned: of its city only what stands
-- after the last comma is kept.
--
-- Only when the account itself is gone, in the app (delete_my_account) or in the dashboard:
-- the dog eraser takes the owner off a dog too, when a report still needs the dog as it is.
-- Nothing changes for the rows there are.

-- Security definer: nobody else may read auth.users.
create or replace function public.tg_dog_account_gone() returns trigger
language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if not exists (select 1 from auth.users where id = old.registered_by) then
    -- As the app writes a place that is only a town (PlaceName.words).
    new.area_label := case
      when new.place_source in ('here', 'photo', 'pinned', 'upload', 'conflict')
      then nullif(btrim(regexp_replace(new.city, '^.*,', '')), '') end;
    new.city := null;
  end if;
  return new;
end $$;
revoke all on function public.tg_dog_account_gone() from public, anon, authenticated;

-- Triggers run by name, and this one must come after dogs_update: on a removed dog that
-- lets nothing change but the ids, and would stop the whole deletion.
create trigger dogs_words_account_gone before update of registered_by on public.dogs
  for each row when (old.registered_by is not null and new.registered_by is null)
  execute function public.tg_dog_account_gone();
