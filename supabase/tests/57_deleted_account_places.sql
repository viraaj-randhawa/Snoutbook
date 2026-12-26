-- 20261226100000: a deleted account's dogs keep only the town in their place's words, as
-- their pin goes too.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(16);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000057a1'),  -- deletes the account in the app
  ('00000000-0000-0000-0000-0000000057b1'),  -- stays
  ('00000000-0000-0000-0000-0000000057c1');  -- is deleted in the dashboard
insert into dogs (id, name, sex, age_band, ear_notch, kind, registered_by, area_label, city,
                  home_source, place_source, place_confidence) values
  ('d57-spot', 'Hero', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Mandi House', 'New Delhi', 'pin', 'pinned', 'high'),
  ('d57-pet', 'Moti', 'male', 'adult', 'no', 'pet', '00000000-0000-0000-0000-0000000057a1', 'Rose Villa', ' ', 'pin', 'pinned', 'high'),
  ('d57-old', 'Kalu', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Block 5, Koramangala', null, 'pin', 'pinned', 'high'),
  ('d57-town', 'Lali', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Pushkar', null, 'pin', 'pinned', 'high'),
  ('d57-gone', 'Bruno', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Soni House', 'Pune', 'pin', 'pinned', 'high'),
  ('d57-word', 'Tim', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Babar Road', 'Madarchod Lane', 'pin', 'pinned', 'high'),
  ('d57-typed', 'Golu', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Rose Villa', 'Babar Road, Mandi House, New Delhi', 'area', 'typed', 'medium'),
  ('d57-gate', 'Chiku', 'male', 'adult', 'no', 'pet', '00000000-0000-0000-0000-0000000057a1', 'Gate 2', 'Rose Villa', 'area', 'typed', 'medium'),
  ('d57-before', 'Raja', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Rose Villa', 'Babar Road, New Delhi', null, null, null),
  ('d57-moved', 'Pinky', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Rose Villa', 'Babar Road, Mandi House, New Delhi', 'pin', 'pinned', 'high'),
  ('d57-other', 'Rani', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057b1', 'Mandi House', 'New Delhi', 'pin', 'pinned', 'high'),
  ('d57-held', 'Bholu', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057b1', 'Mandi House', 'New Delhi', 'pin', 'pinned', 'high'),
  ('d57-dash', 'Sheru', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057c1', 'Mandi House', 'New Delhi', 'here', 'here', 'high');
insert into map_pins (dog_id, cell, kind, name) values ('d57-spot', 'ttnfv2u8', 'street', 'Hero');
update dogs set status = 'archived' where id = 'd57-old';
update dogs set status = 'deleted', deleted_at = now() where id = 'd57-gone';

create function pg_temp.words(p text) returns text language sql as $$
  select coalesce(area_label, '-') || '|' || coalesce(city, '-') from dogs where id = p
$$;

set local role authenticated;
set local request.jwt.claims = '{"sub":"00000000-0000-0000-0000-0000000057a1","role":"authenticated"}';
select lives_ok($$select public.delete_my_account()$$,
  'the account goes, also with a removed dog and a town the word filter refuses');
reset role;
set local request.jwt.claims = '';

select is((select count(*)::int from map_pins where dog_id = 'd57-spot'), 0, 'the pin is gone');
select is(pg_temp.words('d57-spot'), 'New Delhi|-', 'the spot is gone from the words, the town stays');
select is(pg_temp.words('d57-pet'), '-|-', 'no town: no words');
select is(pg_temp.words('d57-old'), '-|-', 'an archived dog too');
select is(pg_temp.words('d57-town'), '-|-', 'a name without a city goes: nobody can tell a town from a spot');
select is(pg_temp.words('d57-gone'), 'Pune|-', 'a removed dog too');
select is(pg_temp.words('d57-word'), 'Madarchod Lane|-', 'the town is not checked again');
select is(pg_temp.words('d57-typed'), '-|-', 'a searched place: its city is typed text, nothing stays');
select is(pg_temp.words('d57-gate'), '-|-', 'also when that text has no comma');
select is(pg_temp.words('d57-before'), '-|-', 'an older dog doesn''t say how its place was set: nothing stays');
select is(pg_temp.words('d57-moved'), 'New Delhi|-', 'a searched place that was moved by hand: only the last part');
select is(pg_temp.words('d57-other'), 'Mandi House|New Delhi', 'another account''s dog keeps its words');

delete from auth.users where id = '00000000-0000-0000-0000-0000000057c1';
select is(pg_temp.words('d57-dash'), 'New Delhi|-', 'an account deleted in the dashboard too');

-- The dog eraser takes the owner off a dog that a report still needs; the account is there.
update dogs set registered_by = null where id = 'd57-held';
select is(pg_temp.words('d57-held'), 'Mandi House|New Delhi', 'a dog held for a report keeps its words');
update dogs set registered_by = '00000000-0000-0000-0000-0000000057b1' where id = 'd57-held';
select is(pg_temp.words('d57-held'), 'Mandi House|New Delhi', 'a dog that gets an owner keeps them too');

select * from finish();
rollback;
