-- The word filter's list updated, the same in all three copies: the app's comment_filter.dart,
-- the service's name_filter.py and name_blocked here (General, 12-31). username_problem has the
-- same Latin entries. Same signatures as in 20261231090000, so the grants and everything
-- that calls these stay as they are. Nothing stored is touched.

-- As in 20261231090000, with the new list, which is prepared with less work than before, and
-- phrases found with stretched letters too, as words are.
create or replace function public.name_blocked(p text) returns boolean
language plpgsql immutable set search_path = public, pg_temp as $$
declare
  words text[] := array[
    'cunt','cunts','bitch','bitches','whore','whores','slut','sluts','fag','fags','faggot',
    'faggots','retard','retards','retarded','kike','kikes','spic','spics','tranny','trannies',
    'paki','pakis','asshole','assholes','bastard','bastards','dickhead','twat','twats','wanker',
    'wankers','kys','fuk','fuking','fck','fcking','fking','gandu','gaandu','randwa','lund','lauda',
    'lavda','loda','lodu','harami','haramzada','haramzade','haramkhor','chamar','bhangi','katua',
    'chinki','bsdk','गांडू','गान्डू','रंडी','लंड','लौड़ा','लोडू','हरामी','चमार','भंगी','कटुआ',
    'banchod','banchot','bainchod','bainchot','bokachod','khankir','haramjada','haramjadi',
    'haramjade','haramzadi','aighalya','aaighalya','ayghalya','aayghalya','aizavadya','ayzavadya',
    'zavadya','zhavadya','yedzava','yedzavya','lavdya','lavdyachya','bhadvya','bhadvyano',
    'bhadkhau','chutya','chutyano','sulemaga','sulemagane','bolimaga','bolimagane','bolimagne',
    'lanjakodaka','lanjakoduku','lanjodaka','erripuku','erripooku','madarchot','madarchut','गांडु',
    'गांडुओं','गांड','गांडीत','रंडियां','रंडियों','रंडीबाज़','लंडों','लौड़े','लौड़ों','हरामियों',
    'कटुए','झवाड्या','झवाड्यांनो','झवाडा','झवाझवी','झवा','झवतो','झवला','झवली','झवून','झवायला',
    'लवडा','लवडे','लवड्या','लवड्याच्या','भड़वा','भड़वे','भडव्या','भडव्यांनो','भाडखाऊ','भाडखाव',
    'रांडेच्या','रांडेचा','रांडेच्यांनो','छिनाल','छिनाळ','चुत्या','चुत्यांनो','মাগী','মাগীর',
    'মাগীরা','মাগীটা','মাগীদের','খানকি','খানকির','খানকী','খানকীর','খানকিমাগী','ভোদা','ভোদার',
    'ভোদায়','গুদ','গুদে','গুদের','গান্ডু','গাণ্ডু','গাঁড়','গাঁড়ে','গাঁড়ের','লেওড়া','ল্যাওড়া',
    'ছিনাল','মালাউন','মালাউনের','হারামি','হারামির','হারামিরা','হারামী','হারামীর','হারামখোর',
    'বেজন্মা','চুদি','চুদির','চুদা','চুদে','চুদতে','চুদবো','চোদা','চোদার','চোদন','లంజ','లంజా',
    'లంజలు','పూకు','పూకులో','మొడ్డ','మొడ్డని','గుద్ద','గుద్దలో','కొజ్జా','దెంగు','దెంగెయ్',
    'దెంగేయ్','దెంగి','దెంగే','దెంగిన','దెంగడం','దెంగాలి','ಸೂಳೆ','ತುಲ್ಲು','ತುಣ್ಣೆ','ಗಾಂಡು',
    'ಚಿನಾಲಿ','ಛಿನಾಲಿ','lawda','lawde','haraami','haraamkhor','haraamzada','haraamzade',
    'haraamzadi','haramiyo','haramiyon','haramkhoro','haramkhoron','haramkhoor','chutiyo','chutye',
    'chutyo','chutyapa','chutyape','randwe','randiyo','randiyon','bhadwe','bhadwo','katue','bsdka',
    'bsdke','bsdwale','bosdk','bosdike','bosdiwala','bosdiwale','bosdiwalo','betichod','madarjaat',
    'madarchood','bhenchood','bhosrike','bhosrika','bhosriwala','bhosriwale','bhosda','bhosde',
    'bhosdk','madharchod','maadharchod','madrchod','madherchod','maadherchod','maadarchod',
    'motherchod','behnchod','bahnchod'];
  fragments text[] := array[
    'fuck','nigger','nigga','motherfuck','madarchod','maderchod','behenchod','bhenchod','benchod',
    'behanchod','bahenchod','bahanchod','bhosdi','bhosad','chutiya','chutiye','chutia','मादरचोद',
    'बहनचोद','भेनचोद','भोसड़','भोसडी','bokachoda','chutmarani','chudmarani','bhikarchot',
    'हरामज़ाद','हरामखोर','भैनचोद','बहिनचोद','चूतिय','चूतिए','चुतिय','चुतिए','आईघाल्य','आयघाल्य',
    'आईझव','आयझव','येडझव','चुतमार','भिकारचोट','বোকাচোদ','চুদাচুদ','চোদাচুদ','চুদমার','চুতমার',
    'বানচোদ','বানচোত','বাঞ্চোদ','বাঞ্চোত','বাইনচোদ','বাইনচোত','মাদারচোদ','মাদারচোত','হারামজাদ',
    'లంజకొడ','లంజాకొడ','లంజోడ','లంజముండ','ఎర్రిపూక','దెంగుతా','దెంగించ','మాదర్చోద','ಸೂಳೆಮಗ',
    'ಸೂಳೇಮಗ','ಸೂಳೆಮುಂಡ','ಬೋಳಿಮಗ','ಮಾದರ್ಚೋದ','मादर्चोद'];
  phrases text[] := array[
    'kill yourself','kill urself','hope you die','madar chod','मादर चोद','बहन चोद','lanja kodaka',
    'lanja koduku','sule magane','boli magane','ಬೋಳಿ ಮಗ','ಬೋಳಿ ಮಗನೆ','ಬೋಳಿ ಮಗನೇ','gaand','gandoo',
    'gaandoo','chootiya','chootiye'];
  word_set text[];
  frag_list text[];
  phrase_list text[];
  leet boolean;
  toks text[];
  joined text;
  w text;
  sq text;
begin
  if p is null or btrim(p) = '' then return false; end if;
  -- The lists normalised as the text is, and each word also with every double collapsed. Latin
  -- entries are written that way already: only the others go through _name_tokens.
  select array_agg(x) into word_set
    from unnest(words) wd, lateral (select case when wd ~ '^[a-z]+$' then wd
           else array_to_string(_name_tokens(wd, false), ' ') end n) a,
         lateral unnest(array[n, regexp_replace(n, '(.)\1+', '\1', 'g')]) x;
  select array_agg(case when f ~ '^[a-z]+$' then f else array_to_string(_name_tokens(f, false), ' ') end)
    into frag_list from unnest(fragments) f;
  select array_agg(' ' || case when ph ~ '^[a-z ]+$' then ph
                            else array_to_string(_name_tokens(ph, false), ' ') end || ' ')
    into phrase_list from unnest(phrases) ph;
  foreach leet in array array[true, false] loop
    toks := _name_tokens(p, leet);
    -- Only initials ("f u c k", "K Y S"): no real full name is that, so read them joined.
    if cardinality(toks) > 1 and not exists (select 1 from unnest(toks) t where char_length(t) > 1) then
      toks := toks || _name_tokens(array_to_string(toks, ''), false);
    end if;
    -- Phrases as typed, or with stretched letters squeezed.
    joined := ' ' || array_to_string(toks, ' ') || ' ';
    sq := regexp_replace(joined, '(.)\1{2,}', '\1', 'g');
    if exists (select 1 from unnest(phrase_list) ph
                where position(ph in joined) > 0 or position(ph in sq) > 0) then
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

-- As in 20261231090000, with the list's new entries and the ones matched only as written.
create or replace function public.username_problem(p text) returns text
language plpgsql immutable set search_path = public as $$
declare
  v text := btrim(coalesce(p, ''));
  leet text;
  plain text;
  t text;
  sq text;
  word_set text[];
  -- The comment filter's whole words (app/lib/features/comments/application/
  -- comment_filter.dart), less "randi" (a name) and "katwa" (a town) (Duet L13).
  words text[] := array[
    'cunt','cunts','bitch','bitches','whore','whores','slut','sluts','fag','fags','faggot',
    'faggots','retard','retards','retarded','kike','kikes','spic','spics','tranny','trannies',
    'paki','pakis','asshole','assholes','bastard','bastards','dickhead','twat','twats','wanker',
    'wankers','kys','fuk','fuking','fck','fcking','fking','gandu','gaandu','randwa','lund','lauda',
    'lavda','loda','lodu','harami','haramzada','haramzade','haramkhor','chamar','bhangi','katua',
    'chinki','bsdk','banchod','banchot','bainchod','bainchot','bokachod','khankir','haramjada',
    'haramjadi','haramjade','haramzadi','aighalya','aaighalya','ayghalya','aayghalya','aizavadya',
    'ayzavadya','zavadya','zhavadya','yedzava','yedzavya','lavdya','lavdyachya','bhadvya',
    'bhadvyano','bhadkhau','chutya','chutyano','sulemaga','sulemagane','bolimaga','bolimagane',
    'bolimagne','lanjakodaka','lanjakoduku','lanjodaka','erripuku','erripooku','madarchot',
    'madarchut','lawda','lawde','haraami','haraamkhor','haraamzada','haraamzade','haraamzadi',
    'haramiyo','haramiyon','haramkhoro','haramkhoron','haramkhoor','chutiyo','chutye','chutyo',
    'chutyapa','chutyape','randwe','randiyo','randiyon','bhadwe','bhadwo','katue','bsdka','bsdke',
    'bsdwale','bosdk','bosdike','bosdiwala','bosdiwale','bosdiwalo','betichod','madarjaat',
    'madarchood','bhenchood','bhosrike','bhosrika','bhosriwala','bhosriwale','bhosda','bhosde',
    'bhosdk','madharchod','maadharchod','madrchod','madherchod','maadherchod','maadarchod',
    'motherchod','behnchod','bahnchod'];
  -- Its fragments (never inside an innocent word) and phrases, which a username can
  -- only hold run together.
  fragments text[] := array[
    'fuck','nigger','nigga','motherfuck','madarchod','maderchod','behenchod','bhenchod','benchod',
    'behanchod','bahenchod','bahanchod','bhosdi','bhosad','chutiya','chutiye','chutia','bokachoda',
    'chutmarani','chudmarani','bhikarchot','killyourself','killurself','hopeyoudie'];
  -- Its single-word phrases: matched as written, never with a double collapsed.
  exact text[] := array['gaand', 'gandoo', 'gaandoo', 'chootiya', 'chootiye'];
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
  -- Each word as written and with every double collapsed ("faggggot" -> "fagot").
  select array_agg(x) into word_set
    from unnest(words) w, lateral unnest(array[w, regexp_replace(w, '(.)\1+', '\1', 'g')]) x;
  word_set := word_set || exact;
  foreach t in array regexp_split_to_array(leet, '[._]+') || regexp_split_to_array(plain, '\.') loop
    -- as written, or with stretched letters squeezed ("fuuuk"); "pakki" stays "pakki".
    sq := regexp_replace(t, '(.)\1{2,}', '\1', 'g');
    if t = any(word_set) or sq = any(word_set)
    then return 'reserved'; end if;
  end loop;
  foreach t in array array[replace(replace(leet, '.', ''), '_', ''), replace(plain, '.', '')] loop
    sq := regexp_replace(t, '(.)\1{2,}', '\1', 'g');
    if exists (select 1 from unnest(fragments) f where position(f in t) > 0 or position(f in sq) > 0)
    then return 'reserved'; end if;
  end loop;
  return null;
end $$;
