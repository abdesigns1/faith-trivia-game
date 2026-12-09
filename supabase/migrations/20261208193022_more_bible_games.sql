-- Add four playable games with a shared authoritative solo and room engine.
alter table app_private.live_room_questions
  drop constraint live_room_questions_mode_check,
  add constraint live_room_questions_mode_check check (
    mode in ('bible-trivia','who-am-i','complete-the-scripture',
             'spin-the-wheel','guess-the-bible-story','church-feud')
  );
alter table app_private.live_rooms add column solo boolean not null default false;

insert into public.games
  (section_id,slug,title,description,kind,status,supports_solo,supports_room,sort_order)
select s.id,v.slug,v.title,v.description,v.kind,'published',true,true,v.sort_order
from public.game_sections s
cross join (values
  ('who-am-i','Who Am I?','Identify Bible people as clues appear.','clue_guess',2),
  ('complete-the-scripture','Complete the Scripture','Fill a missing word in a familiar verse.','fill_blank',3),
  ('spin-the-wheel','Spin the Wheel','Let the wheel choose a Bible challenge.','multiple_choice',4),
  ('guess-the-bible-story','Guess the Bible Story','Name the story as clues appear.','clue_guess',5),
  ('church-feud','Church Feud','Guess the top Faith Trivia house-board answer.','multiple_choice',6)
) as v(slug,title,description,kind,sort_order)
where s.slug='biblical'
on conflict (slug) do update set status='published',supports_solo=true,
  supports_room=true,title=excluded.title,description=excluded.description;

insert into app_private.live_room_questions(mode,difficulty,content)
select q.item->>'mode',d.difficulty,q.item->'content'
from jsonb_array_elements($questions$[{"mode":"complete-the-scripture","content":{"prompt":"The LORD is my shepherd; I shall ___.","reference":"Psalm 23:1 (KJV)","explanation":"The verse ends, “I shall not want.”","category":"Psalms","options":[{"id":"A","label":"want"},{"id":"B","label":"wander"},{"id":"C","label":"fear"},{"id":"D","label":"sleep"}],"answer":"A"}},{"mode":"complete-the-scripture","content":{"prompt":"Be still, and know that I am ___.","reference":"Psalm 46:10 (KJV)","explanation":"The psalm says, “I am God.”","category":"Psalms","options":[{"id":"A","label":"near"},{"id":"B","label":"good"},{"id":"C","label":"strong"},{"id":"D","label":"God"}],"answer":"D"}},{"mode":"complete-the-scripture","content":{"prompt":"Thy word is a lamp unto my ___.","reference":"Psalm 119:105 (KJV)","explanation":"The verse calls God's word a lamp unto our feet.","category":"Psalms","options":[{"id":"A","label":"home"},{"id":"B","label":"hands"},{"id":"C","label":"feet"},{"id":"D","label":"heart"}],"answer":"C"}},{"mode":"complete-the-scripture","content":{"prompt":"Thou shalt love thy neighbour as ___.","reference":"Mark 12:31 (KJV)","explanation":"Jesus says to love your neighbour as yourself.","category":"Teachings","options":[{"id":"A","label":"thy family"},{"id":"B","label":"thyself"},{"id":"C","label":"a brother"},{"id":"D","label":"a friend"}],"answer":"B"}},{"mode":"complete-the-scripture","content":{"prompt":"Seek ye first the kingdom of ___.","reference":"Matthew 6:33 (KJV)","explanation":"Jesus says to seek first the kingdom of God.","category":"Teachings","options":[{"id":"A","label":"God"},{"id":"B","label":"heaven"},{"id":"C","label":"peace"},{"id":"D","label":"Israel"}],"answer":"A"}},{"mode":"complete-the-scripture","content":{"prompt":"Blessed are the ___ in heart.","reference":"Matthew 5:8 (KJV)","explanation":"The beatitude names the pure in heart.","category":"Teachings","options":[{"id":"A","label":"bold"},{"id":"B","label":"wise"},{"id":"C","label":"quiet"},{"id":"D","label":"pure"}],"answer":"D"}},{"mode":"complete-the-scripture","content":{"prompt":"The truth shall make you ___.","reference":"John 8:32 (KJV)","explanation":"Jesus says the truth shall make you free.","category":"Gospels","options":[{"id":"A","label":"ready"},{"id":"B","label":"whole"},{"id":"C","label":"free"},{"id":"D","label":"strong"}],"answer":"C"}},{"mode":"complete-the-scripture","content":{"prompt":"Pray without ___.","reference":"1 Thessalonians 5:17 (KJV)","explanation":"Paul instructs believers to pray without ceasing.","category":"Letters","options":[{"id":"A","label":"rest"},{"id":"B","label":"ceasing"},{"id":"C","label":"worry"},{"id":"D","label":"fear"}],"answer":"B"}},{"mode":"complete-the-scripture","content":{"prompt":"Rejoice in the Lord ___.","reference":"Philippians 4:4 (KJV)","explanation":"The KJV wording is “Rejoice in the Lord alway.”","category":"Letters","options":[{"id":"A","label":"alway"},{"id":"B","label":"today"},{"id":"C","label":"together"},{"id":"D","label":"greatly"}],"answer":"A"}},{"mode":"complete-the-scripture","content":{"prompt":"Fear thou not; for I am with ___.","reference":"Isaiah 41:10 (KJV)","explanation":"God promises, “I am with thee.”","category":"Prophets","options":[{"id":"A","label":"Israel"},{"id":"B","label":"joy"},{"id":"C","label":"peace"},{"id":"D","label":"thee"}],"answer":"D"}},{"mode":"spin-the-wheel","content":{"prompt":"What did God place in the sky as a sign of his covenant with Noah?","reference":"Genesis 9:12–17","explanation":"The rainbow was the sign of the covenant.","category":"Creation","options":[{"id":"A","label":"A rainbow"},{"id":"B","label":"A star"},{"id":"C","label":"A cloud"},{"id":"D","label":"A pillar of fire"}],"answer":"A"}},{"mode":"spin-the-wheel","content":{"prompt":"Who led the Israelites through the sea after leaving Egypt?","reference":"Exodus 14:15–22","explanation":"Moses stretched out his hand as the sea divided.","category":"Exodus","options":[{"id":"A","label":"Joshua"},{"id":"B","label":"Aaron"},{"id":"C","label":"Caleb"},{"id":"D","label":"Moses"}],"answer":"D"}},{"mode":"spin-the-wheel","content":{"prompt":"Which woman became a judge and leader in Israel?","reference":"Judges 4:4–5","explanation":"Deborah judged Israel and led alongside Barak.","category":"Leaders","options":[{"id":"A","label":"Esther"},{"id":"B","label":"Miriam"},{"id":"C","label":"Deborah"},{"id":"D","label":"Ruth"}],"answer":"C"}},{"mode":"spin-the-wheel","content":{"prompt":"At Cana, Jesus turned water into what?","reference":"John 2:1–11","explanation":"The water became wine at the wedding in Cana.","category":"Miracles","options":[{"id":"A","label":"Honey"},{"id":"B","label":"Wine"},{"id":"C","label":"Oil"},{"id":"D","label":"Milk"}],"answer":"B"}},{"mode":"spin-the-wheel","content":{"prompt":"In Jesus' story, who helped the injured traveler?","reference":"Luke 10:30–35","explanation":"The Samaritan stopped and cared for the traveler.","category":"Parables","options":[{"id":"A","label":"A Samaritan"},{"id":"B","label":"A priest"},{"id":"C","label":"A Levite"},{"id":"D","label":"A soldier"}],"answer":"A"}},{"mode":"spin-the-wheel","content":{"prompt":"Who climbed a sycamore tree to see Jesus?","reference":"Luke 19:1–4","explanation":"Zacchaeus climbed the tree so he could see Jesus.","category":"People","options":[{"id":"A","label":"Nicodemus"},{"id":"B","label":"Matthew"},{"id":"C","label":"Bartimaeus"},{"id":"D","label":"Zacchaeus"}],"answer":"D"}},{"mode":"spin-the-wheel","content":{"prompt":"Where was Jesus born?","reference":"Luke 2:4–7","explanation":"Jesus was born in Bethlehem.","category":"Places","options":[{"id":"A","label":"Capernaum"},{"id":"B","label":"Jericho"},{"id":"C","label":"Bethlehem"},{"id":"D","label":"Nazareth"}],"answer":"C"}},{"mode":"spin-the-wheel","content":{"prompt":"Who spoke to the crowd on the day of Pentecost?","reference":"Acts 2:14–41","explanation":"Peter addressed the crowd after the Spirit came.","category":"Early Church","options":[{"id":"A","label":"Stephen"},{"id":"B","label":"Peter"},{"id":"C","label":"Paul"},{"id":"D","label":"John"}],"answer":"B"}},{"mode":"spin-the-wheel","content":{"prompt":"Who asked God for wisdom to lead the people?","reference":"1 Kings 3:5–12","explanation":"Solomon asked for an understanding heart.","category":"Wisdom","options":[{"id":"A","label":"Solomon"},{"id":"B","label":"David"},{"id":"C","label":"Samuel"},{"id":"D","label":"Saul"}],"answer":"A"}},{"mode":"spin-the-wheel","content":{"prompt":"Which prophet traveled to Nineveh after being rescued from a great fish?","reference":"Jonah 3:1–3","explanation":"Jonah went to Nineveh after his rescue.","category":"Journeys","options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Isaiah"},{"id":"C","label":"Amos"},{"id":"D","label":"Jonah"}],"answer":"D"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A warning came before a great flood.","A large vessel sheltered a family and animals.","A rainbow followed the waters."],"reference":"Genesis 6–9","explanation":"Noah built the ark before the flood.","category":"Genesis","options":[{"id":"A","label":"Noah's ark"},{"id":"B","label":"The crossing of the sea"},{"id":"C","label":"The tower of Babel"},{"id":"D","label":"The garden of Eden"}],"answer":"A"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A people fled a ruler in Egypt.","Water stood apart as they traveled.","They crossed on dry ground."],"reference":"Exodus 14:15–31","explanation":"Israel crossed the sea after leaving Egypt.","category":"Exodus","options":[{"id":"A","label":"The Jordan crossing"},{"id":"B","label":"The flood"},{"id":"C","label":"The storm on the lake"},{"id":"D","label":"The crossing of the Red Sea"}],"answer":"D"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A city had strong walls.","The people marched around it for days.","The walls fell after a shout."],"reference":"Joshua 6:1–20","explanation":"The walls of Jericho fell after Israel marched around them.","category":"Joshua","options":[{"id":"A","label":"The fall of Jerusalem"},{"id":"B","label":"The building of Nineveh"},{"id":"C","label":"The fall of Jericho"},{"id":"D","label":"The tower of Babel"}],"answer":"C"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A young shepherd faced a champion.","He refused heavy armor.","A stone from a sling brought victory."],"reference":"1 Samuel 17:32–50","explanation":"David defeated Goliath with a sling and stone.","category":"Kings","options":[{"id":"A","label":"Gideon's battle"},{"id":"B","label":"David and Goliath"},{"id":"C","label":"Samson and the lion"},{"id":"D","label":"Jonathan and the Philistines"}],"answer":"B"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A prophet tried to flee by sea.","A storm troubled the sailors.","A great fish swallowed him."],"reference":"Jonah 1:1–17","explanation":"Jonah was swallowed by a great fish.","category":"Prophets","options":[{"id":"A","label":"Jonah and the fish"},{"id":"B","label":"Noah and the flood"},{"id":"C","label":"Paul's shipwreck"},{"id":"D","label":"Jesus calms the storm"}],"answer":"A"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A faithful man kept praying.","He was placed among lions.","He was found unharmed in the morning."],"reference":"Daniel 6:10–23","explanation":"Daniel survived the lions' den.","category":"Daniel","options":[{"id":"A","label":"David and the lion"},{"id":"B","label":"Elijah in the wilderness"},{"id":"C","label":"Samson and the lion"},{"id":"D","label":"Daniel in the lions' den"}],"answer":"D"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["Three friends would not bow to an image.","They were thrown into a furnace.","They emerged unharmed."],"reference":"Daniel 3:12–27","explanation":"Shadrach, Meshach, and Abednego survived the furnace.","category":"Daniel","options":[{"id":"A","label":"Pentecost"},{"id":"B","label":"Elijah on Mount Carmel"},{"id":"C","label":"The fiery furnace"},{"id":"D","label":"The burning bush"}],"answer":"C"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A crowd followed Jesus to a quiet place.","A boy had a small meal.","Thousands ate and food remained."],"reference":"John 6:5–13","explanation":"Jesus fed the crowd from five loaves and two fish.","category":"Gospels","options":[{"id":"A","label":"Manna in the wilderness"},{"id":"B","label":"Feeding the five thousand"},{"id":"C","label":"The wedding at Cana"},{"id":"D","label":"The last supper"}],"answer":"B"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A traveler was attacked on the road.","Two passersby did not stop.","A stranger cared for him."],"reference":"Luke 10:30–35","explanation":"Jesus' parable describes a Samaritan who helped the wounded man.","category":"Parables","options":[{"id":"A","label":"The good Samaritan"},{"id":"B","label":"The prodigal son"},{"id":"C","label":"The lost sheep"},{"id":"D","label":"The rich fool"}],"answer":"A"}},{"mode":"guess-the-bible-story","content":{"prompt":"Which Bible story is this?","clues":["A tomb had been sealed.","Visitors found its stone moved.","The risen Jesus appeared to his followers."],"reference":"Matthew 28:1–10","explanation":"Jesus rose from the dead and appeared to his followers.","category":"Gospels","options":[{"id":"A","label":"The raising of Lazarus"},{"id":"B","label":"The empty tomb of Joseph"},{"id":"C","label":"The transfiguration"},{"id":"D","label":"The resurrection of Jesus"}],"answer":"D"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for something people bring to Bible study?","reference":"Faith Trivia house board","explanation":"The house board's top answer is a Bible.","category":"Church Life","options":[{"id":"A","label":"A Bible"},{"id":"B","label":"A notebook"},{"id":"C","label":"A pen"},{"id":"D","label":"A water bottle"}],"answer":"A"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a way to welcome a newcomer?","reference":"Faith Trivia house board","explanation":"A warm greeting takes the top spot.","category":"Welcome","options":[{"id":"A","label":"Show them a seat"},{"id":"B","label":"Offer a programme"},{"id":"C","label":"Introduce a friend"},{"id":"D","label":"Greet them warmly"}],"answer":"D"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a church music instrument?","reference":"Faith Trivia house board","explanation":"The keyboard leads this house board.","category":"Music","options":[{"id":"A","label":"Drums"},{"id":"B","label":"Bass"},{"id":"C","label":"Keyboard"},{"id":"D","label":"Guitar"}],"answer":"C"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a Bible story children often act out?","reference":"Faith Trivia house board","explanation":"Noah's ark is the house board's top pick.","category":"Stories","options":[{"id":"A","label":"Jonah and the fish"},{"id":"B","label":"Noah's ark"},{"id":"C","label":"David and Goliath"},{"id":"D","label":"Daniel and the lions"}],"answer":"B"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a good team game night snack?","reference":"Faith Trivia house board","explanation":"Popcorn tops this playful house board.","category":"Game Night","options":[{"id":"A","label":"Popcorn"},{"id":"B","label":"Biscuits"},{"id":"C","label":"Fruit"},{"id":"D","label":"Crisps"}],"answer":"A"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a way to help at a church event?","reference":"Faith Trivia house board","explanation":"Setting up chairs is the top answer here.","category":"Service","options":[{"id":"A","label":"Serve refreshments"},{"id":"B","label":"Guide parking"},{"id":"C","label":"Clean up"},{"id":"D","label":"Set up chairs"}],"answer":"D"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a familiar Sunday greeting?","reference":"Faith Trivia house board","explanation":"Good morning leads the greeting board.","category":"Sunday","options":[{"id":"A","label":"Peace be with you"},{"id":"B","label":"Hello"},{"id":"C","label":"Good morning"},{"id":"D","label":"Welcome"}],"answer":"C"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for something a small group might share?","reference":"Faith Trivia house board","explanation":"Prayer requests top this house board.","category":"Groups","options":[{"id":"A","label":"A testimony"},{"id":"B","label":"Prayer requests"},{"id":"C","label":"A meal"},{"id":"D","label":"A verse"}],"answer":"B"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a church volunteer role?","reference":"Faith Trivia house board","explanation":"Usher takes the top spot on this board.","category":"Service","options":[{"id":"A","label":"Usher"},{"id":"B","label":"Choir member"},{"id":"C","label":"Sound operator"},{"id":"D","label":"Greeter"}],"answer":"A"}},{"mode":"church-feud","content":{"prompt":"Faith Trivia house board: what is the top answer for a way to remember a verse?","reference":"Faith Trivia house board","explanation":"Repeating a verse aloud tops the house board.","category":"Learning","options":[{"id":"A","label":"Write it down"},{"id":"B","label":"Sing it"},{"id":"C","label":"Discuss it"},{"id":"D","label":"Repeat it aloud"}],"answer":"D"}}]$questions$::jsonb) q(item)
cross join (values ('easy'),('medium'),('hard')) d(difficulty);

create or replace function app_private.live_room_command(p_action text, p_payload jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_room app_private.live_rooms%rowtype;
  v_player app_private.live_room_players%rowtype;
  v_name text;
  v_mode text;
  v_difficulty text;
  v_question_count integer;
  v_max_questions integer;
  v_solo boolean := false;
  v_time_limit integer;
  v_deck jsonb;
  v_question jsonb;
  v_players jsonb;
  v_prompt text;
  v_clue_count integer;
  v_exposed boolean;
  v_answer text;
  v_elapsed integer;
  v_now timestamptz := clock_timestamp();
begin
  if v_user is null then raise exception 'Sign in to play a group game.' using errcode='28000'; end if;
  if p_action in ('create_room', 'create_solo', 'join_room') then
    v_name := btrim(coalesce(p_payload->>'name', ''));
    if char_length(v_name) not between 2 and 24 then
      raise exception 'Enter a player name from 2 to 24 characters.' using errcode='22023';
    end if;
  end if;
  if p_action in ('create_room','create_solo') then
    v_mode := p_payload->>'mode';
    v_difficulty := p_payload->>'difficulty';
    if v_mode not in ('bible-trivia','who-am-i','complete-the-scripture','spin-the-wheel','guess-the-bible-story','church-feud') or v_difficulty not in ('easy','medium','hard') then
      raise exception 'Choose a game and difficulty.' using errcode='22023';
    end if;
    if (select count(*) from app_private.live_rooms where host_id=v_user and created_at>v_now-interval '1 minute') >= 3 then
      raise exception 'Please wait before creating another room.' using errcode='22023';
    end if;
    v_solo := p_action='create_solo';
    v_max_questions := case when v_mode='bible-trivia' then 50 else 10 end;
    v_question_count := 10;
    v_time_limit := 20;
    if v_solo then
      if coalesce(p_payload->>'question_count','') !~ '^[0-9]{1,2}$'
          or coalesce(p_payload->>'time_limit_seconds','') !~ '^[0-9]{1,3}$' then
        raise exception 'Enter whole-number game settings.' using errcode='22023';
      end if;
      v_question_count := (p_payload->>'question_count')::integer;
      v_time_limit := (p_payload->>'time_limit_seconds')::integer;
      if v_question_count < 1 or v_question_count > v_max_questions
          or v_time_limit not between 5 and 120 then
        raise exception 'Choose 1 to % questions and 5 to 120 seconds.', v_max_questions using errcode='22023';
      end if;
    end if;
    select jsonb_agg(content) into v_deck from (
      select content from app_private.live_room_questions
      where mode=v_mode and (v_mode='bible-trivia' or difficulty=v_difficulty)
      order by case when difficulty=v_difficulty then 0 else 1 end, random()
      limit v_question_count
    ) picked;
    if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < v_question_count then
      raise exception 'This game needs more questions.' using errcode='22023';
    end if;
    insert into app_private.live_rooms
      (code,host_id,mode,difficulty,deck,question_count,time_limit_seconds,solo,status,deadline_at)
    values
      (upper(substr(md5(gen_random_uuid()::text),1,12)),v_user,v_mode,v_difficulty,v_deck,
       v_question_count,v_time_limit,v_solo,
       case when v_solo then 'question_open' else 'lobby' end,
       case when v_solo then v_now+make_interval(secs=>v_time_limit) else null end)
    returning * into v_room;
    insert into app_private.live_room_players(room_id,user_id,name)
    values (v_room.id,v_user,v_name);
  elsif p_action = 'join_room' then
    select * into v_room from app_private.live_rooms
    where code=upper(btrim(coalesce(p_payload->>'code',''))) for update;
    if not found or v_room.status <> 'lobby' or v_room.expires_at <= v_now then
      raise exception 'That room code is invalid or expired.' using errcode='22023';
    end if;
    if not exists (select 1 from app_private.live_room_players where room_id=v_room.id and user_id=v_user) then
      if (select count(*) from app_private.live_room_players where room_id=v_room.id) >= 10 then
        raise exception 'This room is full.' using errcode='22023';
      end if;
      insert into app_private.live_room_players(room_id,user_id,name)
      values (v_room.id,v_user,v_name);
    end if;
  else
    begin
      select * into v_room from app_private.live_rooms where id=(p_payload->>'id')::uuid for update;
    exception when invalid_text_representation then
      raise exception 'Room not found.' using errcode='22023';
    end;
    if not found or v_room.expires_at <= v_now then
      raise exception 'Room expired. Start a new one.' using errcode='22023';
    end if;
    if not exists (select 1 from app_private.live_room_players where room_id=v_room.id and user_id=v_user) then
      raise exception 'You are not in this room.' using errcode='28000';
    end if;
    if v_room.status='question_open' and v_now >= v_room.deadline_at then
      update app_private.live_rooms set status='reveal', reveal_at=v_now where id=v_room.id;
      v_room.status := 'reveal'; v_room.reveal_at := v_now;
    end if;
    if v_room.status='reveal' and v_now >= v_room.reveal_at+interval '4 seconds' then
      if v_room.round_index >= v_room.question_count then
        update app_private.live_rooms set status='completed',round_index=v_room.question_count+1 where id=v_room.id;
      else
        update app_private.live_rooms set status='question_open',round_index=round_index+1,
          deadline_at=v_now+make_interval(secs => v_room.time_limit_seconds),reveal_at=null where id=v_room.id;
        update app_private.live_room_players set answer=null where room_id=v_room.id;
      end if;
    end if;
    if p_action='ready' then
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      update app_private.live_room_players set ready=not ready where room_id=v_room.id and user_id=v_user;
    elsif p_action='configure_room' then
      if v_room.host_id <> v_user then raise exception 'Only the host can change game settings.' using errcode='28000'; end if;
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      v_difficulty := p_payload->>'difficulty';
      if coalesce(v_difficulty,'') not in ('easy','medium','hard') then
        raise exception 'Choose a difficulty.' using errcode='22023';
      end if;
      if coalesce(p_payload->>'question_count','') !~ '^[0-9]{1,2}$' then
        raise exception 'Enter 1 to 10 questions.' using errcode='22023';
      end if;
      if coalesce(p_payload->>'time_limit_seconds','') !~ '^[0-9]{1,3}$' then
        raise exception 'Enter 5 to 120 seconds per question.' using errcode='22023';
      end if;
      v_question_count := (p_payload->>'question_count')::integer;
      v_time_limit := (p_payload->>'time_limit_seconds')::integer;
      v_max_questions := case when v_room.mode='bible-trivia' then 50 else 10 end;
      if v_question_count < 1 or v_question_count > v_max_questions then
        raise exception 'Enter 1 to % questions.', v_max_questions using errcode='22023';
      end if;
      if v_time_limit not between 5 and 120 then
        raise exception 'Enter 5 to 120 seconds per question.' using errcode='22023';
      end if;
      select jsonb_agg(content) into v_deck from (
        select content from app_private.live_room_questions
        where mode=v_room.mode
          and (v_room.mode='bible-trivia' or difficulty=v_difficulty)
        order by case when difficulty=v_difficulty then 0 else 1 end, random()
        limit v_question_count
      ) picked;
      if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < v_question_count then
        raise exception 'This game needs more questions.' using errcode='22023';
      end if;
      update app_private.live_rooms
      set difficulty=v_difficulty, question_count=v_question_count,
        time_limit_seconds=v_time_limit, deck=v_deck, round_index=1,
        deadline_at=null, reveal_at=null
      where id=v_room.id;
      update app_private.live_room_players
      set ready=false, answer=null where room_id=v_room.id;
    elsif p_action='start_room' then
      if v_room.host_id <> v_user then raise exception 'Only the host can start.' using errcode='28000'; end if;
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      if (select count(*) from app_private.live_room_players where room_id=v_room.id) < 2 or
         exists (select 1 from app_private.live_room_players where room_id=v_room.id and not ready) then
        raise exception 'At least two players must join and everyone must be ready.' using errcode='22023';
      end if;
      update app_private.live_rooms set status='question_open',deadline_at=v_now+make_interval(secs => v_room.time_limit_seconds) where id=v_room.id;
    elsif p_action='answer' then
      if v_room.status <> 'question_open' or v_now >= v_room.deadline_at then
        raise exception 'This question has closed.' using errcode='22023';
      end if;
      v_answer := p_payload->>'option';
      if v_answer not in ('A','B','C','D') then raise exception 'Choose an answer.' using errcode='22023'; end if;
      v_question := v_room.deck->(v_room.round_index-1);
      update app_private.live_room_players
      set answer=v_answer,
          score=score+case when v_answer=v_question->>'answer' then 100 else 0 end,
          correct=correct+case when v_answer=v_question->>'answer' then 1 else 0 end
      where room_id=v_room.id and user_id=v_user and answer is null;
    elsif p_action='leave_room' then
      if v_room.solo then
        delete from app_private.live_rooms where id=v_room.id;
        return '{"left":true}'::jsonb;
      end if;
      if v_room.status <> 'lobby' then raise exception 'A running room stays available until results.' using errcode='22023'; end if;
      delete from app_private.live_room_players where room_id=v_room.id and user_id=v_user;
      if not exists(select 1 from app_private.live_room_players where room_id=v_room.id) then
        delete from app_private.live_rooms where id=v_room.id;
      elsif v_room.host_id=v_user then
        update app_private.live_rooms set host_id=(
          select user_id from app_private.live_room_players where room_id=v_room.id order by joined_at limit 1
        ) where id=v_room.id;
      end if;
      return '{"left":true}'::jsonb;
    elsif p_action <> 'snapshot' then
      raise exception 'Unknown room action.' using errcode='22023';
    end if;
  end if;
  select * into v_room from app_private.live_rooms where id=v_room.id;
  select * into v_player from app_private.live_room_players where room_id=v_room.id and user_id=v_user;
  v_exposed := v_room.status in ('reveal','completed');
  v_question := v_room.deck->(least(v_room.round_index,v_room.question_count)-1);
  v_elapsed := greatest(0,v_room.time_limit_seconds-ceil(extract(epoch from (v_room.deadline_at-v_now)))::integer);
  if v_mode is null then v_mode:=v_room.mode; end if;
  if v_room.mode in ('who-am-i','guess-the-bible-story') then
    v_clue_count := case
      when v_exposed then 3
      when v_room.difficulty='easy' then case when v_elapsed>=v_room.time_limit_seconds*0.5 then 3 else 2 end
      when v_room.difficulty='medium' then case when v_elapsed>=v_room.time_limit_seconds*0.65 then 3 when v_elapsed>=v_room.time_limit_seconds*0.3 then 2 else 1 end
      else case when v_elapsed>=v_room.time_limit_seconds*0.6 then 2 else 1 end end;
    select string_agg(value,'  •  ' order by ord) into v_prompt
    from jsonb_array_elements_text(v_question->'clues') with ordinality t(value,ord)
    where ord<=v_clue_count;
  else
    v_prompt:=v_question->>'prompt';
  end if;
  select coalesce(jsonb_agg(jsonb_build_object(
    'name',p.name,'ready',p.ready,'score',p.score-case when v_room.status='question_open' and p.answer=v_question->>'answer' then 100 else 0 end,
    'correct',p.correct-case when v_room.status='question_open' and p.answer=v_question->>'answer' then 1 else 0 end,
    'me',p.user_id=v_user,'host',p.user_id=v_room.host_id
  ) order by p.joined_at),'[]'::jsonb) into v_players
  from app_private.live_room_players p where p.room_id=v_room.id;
  return jsonb_build_object(
    'session_id',v_room.id,'status',v_room.status,'mode',v_room.mode,'difficulty',v_room.difficulty,
    'room_code',case when v_room.solo then null else v_room.code end,
    'solo',v_room.solo,'category',v_question->>'category',
    'host',v_room.host_id=v_user,'players',v_players,
    'question_count',v_room.question_count,'time_limit_seconds',v_room.time_limit_seconds,
    'round_index',least(v_room.round_index,v_room.question_count),'prompt',v_prompt,
    'options',v_question->'options',
    'source_reference',case when v_exposed then v_question->>'reference' else null end,
    'deadline_at',case when v_room.status='question_open' then v_room.deadline_at else null end,
    'selected_option_id',v_player.answer,
    'correct_option_id',case when v_exposed then v_question->>'answer' else null end,
    'explanation',case when v_exposed then v_question->>'explanation' else null end,
    'points',case when v_exposed and v_player.answer=v_question->>'answer' then 100 else 0 end,
    'score',v_player.score-case when v_room.status='question_open' and v_player.answer=v_question->>'answer' then 100 else 0 end,
    'correct_count',v_player.correct-case when v_room.status='question_open' and v_player.answer=v_question->>'answer' then 1 else 0 end
  );
end;
$$;

revoke all on function app_private.live_room_command(text,jsonb) from public,anon;
grant execute on function app_private.live_room_command(text,jsonb) to authenticated;
