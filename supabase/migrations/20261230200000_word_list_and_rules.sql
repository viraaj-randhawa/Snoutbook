-- The word filter's list and rules updated, the same in all three copies (General, 12-30):
-- the app's comment_filter.dart, the service's name_filter.py and name_blocked here.
-- tools/fixtures/word_filter_cases.json is run against each of them.
--
-- place_blocked and username_problem follow. Same signatures, so the grants and everything
-- that calls these stay as they are: display_name_reserved (people's names), tg_dog_words
-- (dogs), set_username and username_status. They check only what is new or changed; nothing
-- stored is touched.
--
-- What name_blocked does differently from the other two copies is unchanged, see
-- 20261215190100: "randi" and "chutia" as whole words, and initials.

-- The filter's tokens: lower case; signs that don't change the word (zero-width joiners,
-- visarga, avagraha) dropped; digits and symbols read as letters when p_leet; Devanagari and
-- Bengali letters with a nukta read as the bare letter; half n or half retroflex n before
-- "da", and chandrabindu after a vowel sign, read as anusvara. A word is letters of one kind:
-- Latin, or an Indian script (Devanagari to Malayalam) without its digits and full stops.
create or replace function public._name_tokens(p text, p_leet boolean) returns text[]
language plpgsql immutable set search_path = public, pg_temp as $$
declare
  s text := translate(lower(coalesce(p, '')), U&'\200C\200D\0903\093D', '');
begin
  if p_leet then s := translate(s, '013457@$!*', 'oieastasiu'); end if;
  -- The last two of the first list (the combining nuktas) have no partner: dropped.
  s := translate(s, U&'\0958\0959\095A\095B\095C\095D\095E\095F\09DC\09DD\09DF\093C\09BC',
                    U&'\0915\0916\0917\091C\0921\0922\092B\092F\09A1\09A2\09AF');
  s := regexp_replace(s, U&'[\0923\0928]\094D(?=\0921)', U&'\0902', 'g');
  s := regexp_replace(s, U&'([\093E-\094C])\0901', U&'\\1\0902', 'g');
  return array(select m.w[1] from regexp_matches(s,
    U&'([a-z]+|[\0900-\0963\0971-\09E5\09F0-\0A65\0A70-\0AE5\0AF0-\0B65\0B70-\0BE5'
     '\0BF0-\0C65\0C70-\0CE5\0CF0-\0D65\0D70-\0D7F]+)', 'g') with ordinality m(w, n) order by m.n);
end $$;

create or replace function public.name_blocked(p text) returns boolean
language plpgsql immutable set search_path = public, pg_temp as $$
declare
  words text[] := array[
    'cunt','cunts','bitch','bitches','whore','whores','slut','sluts','fag','fags','faggot',
    'faggots','retard','retards','retarded','kike','kikes','spic','spics','tranny','trannies',
    'paki','pakis','asshole','assholes','bastard','bastards','dickhead','twat','twats',
    'wanker','wankers','kys','fuk','fuking','fck','fcking','fking','gandu','gaandu','randwa',
    'lund','lauda','lavda','loda','lodu','harami','haramzada','haramzade','haramkhor','chamar',
    'bhangi','katua','chinki','bsdk','गांडू','गान्डू','रंडी','लंड','लौड़ा','लोडू','हरामी',
    'हरामज़ादा','हरामखोर','चमार','भंगी','कटुआ'];
  fragments text[] := array[
    'fuck','nigger','nigga','motherfuck','madarchod','maderchod','behenchod','bhenchod',
    'benchod','behanchod','bahenchod','bahanchod','bhosdi','bhosad','chutiya','chutiye',
    'chutia','मादरचोद','बहनचोद','भेनचोद','भोसड़','भोसडी','चूतिया','चुतिया'];
  phrases text[] := array['kill yourself','kill urself','hope you die',
    'madar chod','मादर चोद','बहन चोद'];
  word_set text[];
  frag_list text[];
  phrase_list text[];
  leet boolean;
  toks text[];
  w text;
  sq text;
begin
  if p is null or btrim(p) = '' then return false; end if;
  -- The lists normalised as the text is, and each word also with every double collapsed.
  select array_agg(x) into word_set
    from unnest(words) wd, lateral (select array_to_string(_name_tokens(wd, false), ' ') n) a,
         lateral unnest(array[n, regexp_replace(n, '(.)\1+', '\1', 'g')]) x;
  select array_agg(array_to_string(_name_tokens(f, false), ' ')) into frag_list from unnest(fragments) f;
  select array_agg(' ' || array_to_string(_name_tokens(ph, false), ' ') || ' ') into phrase_list
    from unnest(phrases) ph;
  foreach leet in array array[true, false] loop
    toks := _name_tokens(p, leet);
    -- Only initials ("f u c k", "K Y S"): no real full name is that, so read them joined.
    if cardinality(toks) > 1 and not exists (select 1 from unnest(toks) t where char_length(t) > 1) then
      toks := toks || _name_tokens(array_to_string(toks, ''), false);
    end if;
    if exists (select 1 from unnest(phrase_list) ph
                where position(ph in ' ' || array_to_string(toks, ' ') || ' ') > 0) then
      return true;
    end if;
    foreach w in array toks loop
      if w = 'chutia' then continue; end if;  -- the surname, as a whole word
      sq := regexp_replace(w, '(.)\1{2,}', '\1', 'g');  -- stretched letters: "fuuuck"
      if w = any(word_set) or sq = any(word_set)
         or exists (select 1 from unnest(frag_list) f where position(f in w) > 0 or position(f in sq) > 0)
      then return true; end if;
    end loop;
  end loop;
  return false;
end $$;

-- As in 20261225180000, but a word ends where its Latin letters end, as in the app's _placeWords.
create or replace function public.place_blocked(p text) returns boolean
language sql immutable set search_path = public, pg_temp as $$
  select name_blocked(regexp_replace(p,
    '(?<![a-z0-9_])(bhangi|chamar|lund)(?![a-z0-9_])|भंगी|चमार', ' ', 'gi'))
$$;

-- As in 20261215190000, with the list's new entries.
create or replace function public.username_problem(p text) returns text
language plpgsql immutable set search_path = public as $$
declare
  v text := btrim(coalesce(p, ''));
  leet text;
  plain text;
  t text;
  -- The comment filter's whole words (app/lib/features/comments/application/
  -- comment_filter.dart), less "randi" (a name) and "katwa" (a town) (Duet L13).
  words text[] := array[
    'cunt','cunts','bitch','bitches','whore','whores','slut','sluts','fag','fags','faggot',
    'faggots','retard','retards','retarded','kike','kikes','spic','spics','tranny','trannies',
    'paki','pakis','asshole','assholes','bastard','bastards','dickhead','twat','twats','wanker',
    'wankers','kys','fuk','fuking','fck','fcking','fking',
    'gandu','gaandu','randwa','lund','lauda','lavda','loda','lodu','harami','haramzada',
    'haramzade','haramkhor','chamar','bhangi','katua','chinki','bsdk'];
  -- Its fragments (never inside an innocent word) and phrases, which a username can
  -- only hold run together.
  fragments text[] := array[
    'fuck','nigger','nigga','motherfuck','madarchod','maderchod','behenchod','bhenchod',
    'benchod','behanchod','bahenchod','bahanchod','bhosdi','bhosad','chutiya','chutiye','chutia',
    'killyourself','killurself','hopeyoudie'];
  reserved text[] := array[
    'snoutbook','pawid','admin','administrator','support','help','helpdesk','official','mod',
    'mods','moderator','staff','team','root','system','sysadmin','null','undefined','none',
    'nobody','me','you','anonymous','neighbor','neighbour','aneighbor','everyone','here',
    'settings','account','accounts','security','privacy','legal','terms','api','www','mail',
    'email','info','contact','abuse','report','reports','owner','dev','test','bot','app',
    'apple','google','verified','delete','deleted'];
begin
  if v = '' or octet_length(v) <> char_length(v) then return 'invalid'; end if;  -- ASCII only
  v := lower(v);
  if v !~ '^[a-z][a-z0-9_.]{2,19}$' or v ~ '\.\.' or v ~ '\.$' then return 'invalid'; end if;
  -- Also with digits read as letters and every break and other digit dropped, so
  -- snoutb00k, snout.book, adm1n and admin_ are caught too (sb15's review).
  t := regexp_replace(translate(v, '013457', 'oieast'), '[^a-z]', '', 'g');
  -- snoutbook anywhere; pawid only at the start or as a part of its own, since it
  -- runs across real names (deepa_widanage).
  if v = any(reserved) or t = any(reserved) or v ~ 'snoutbook' or t ~ 'snoutbook' or t ~ '^pawid'
     or exists (select 1 from regexp_split_to_table(v, '[._]+') w
                 where regexp_replace(translate(w, '013457', 'oieast'), '[^a-z]', '', 'g') = 'pawid')
  then return 'reserved'; end if;
  -- Two readings, as the comment filter: digits as letters ("b1tch"), and digits as breaks.
  leet := translate(v, '013457', 'oieast');
  plain := regexp_replace(v, '[^a-z]+', '.', 'g');
  foreach t in array regexp_split_to_array(leet, '[._]+') || regexp_split_to_array(plain, '\.') loop
    -- as written or with stretched letters squeezed ("fuuuk"), against each word as
    -- written and fully collapsed ("faggggot" -> "fagot"); "pakki" stays "pakki".
    if exists (select 1 from unnest(words) w
                where w = t or w = regexp_replace(t, '(.)\1{2,}', '\1', 'g')
                   or regexp_replace(w, '(.)\1+', '\1', 'g') in (t, regexp_replace(t, '(.)\1{2,}', '\1', 'g')))
    then return 'reserved'; end if;
  end loop;
  foreach t in array array[replace(replace(leet, '.', ''), '_', ''), replace(plain, '.', '')] loop
    if exists (select 1 from unnest(fragments) f
                where position(f in t) > 0 or position(f in regexp_replace(t, '(.)\1{2,}', '\1', 'g')) > 0)
    then return 'reserved'; end if;
  end loop;
  return null;
end $$;
