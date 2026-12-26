-- 20261226100000: a deleted account's dogs keep only the town in their place's words, as
-- their pin goes too.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;
select plan(12);

insert into auth.users (id) values
  ('00000000-0000-0000-0000-0000000057a1'),  -- deletes the account in the app
  ('00000000-0000-0000-0000-0000000057b1'),  -- stays
  ('00000000-0000-0000-0000-0000000057c1');  -- is deleted in the dashboard
insert into dogs (id, name, sex, age_band, ear_notch, kind, registered_by, area_label, city) values
  ('d57-spot', 'Hero', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Mandi House', 'New Delhi'),
  ('d57-pet', 'Moti', 'male', 'adult', 'no', 'pet', '00000000-0000-0000-0000-0000000057a1', 'Rose Villa', ' '),
  ('d57-old', 'Kalu', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Block 5, Koramangala', null),
  ('d57-town', 'Lali', 'female', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Pushkar', null),
  ('d57-gone', 'Bruno', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Soni House', 'Pune'),
  ('d57-word', 'Tim', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057a1', 'Babar Road', 'Madarchod Lane'),
  ('d57-other', 'Rani', 'female', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057b1', 'Mandi House', 'New Delhi'),
  ('d57-held', 'Bholu', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057b1', 'Mandi House', 'New Delhi'),
  ('d57-dash', 'Sheru', 'male', 'adult', 'no', 'street', '00000000-0000-0000-0000-0000000057c1', 'Mandi House', 'New Delhi');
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
