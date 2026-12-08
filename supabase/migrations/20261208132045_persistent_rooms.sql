-- Persistent, member-only group matches for Vercel and local development.
-- Answer keys and state live in app_private; clients only call the checked RPC.
create table app_private.live_room_questions (
  id uuid primary key default gen_random_uuid(),
  mode text not null check (mode in ('bible-trivia', 'who-am-i')),
  difficulty text not null check (difficulty in ('easy', 'medium', 'hard')),
  content jsonb not null
);
create index live_room_questions_pool_idx on app_private.live_room_questions(mode, difficulty);

create table app_private.live_rooms (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  host_id uuid not null references auth.users(id) on delete cascade,
  mode text not null,
  difficulty text not null,
  status text not null default 'lobby' check (status in ('lobby', 'question_open', 'reveal', 'completed')),
  round_index integer not null default 1,
  deadline_at timestamptz,
  reveal_at timestamptz,
  deck jsonb not null,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default (now() + interval '2 hours')
);
create index live_rooms_host_recent_idx on app_private.live_rooms(host_id, created_at desc);

create table app_private.live_room_players (
  room_id uuid not null references app_private.live_rooms(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  name text not null check (name = btrim(name) and char_length(name) between 2 and 24),
  ready boolean not null default false,
  score integer not null default 0,
  correct integer not null default 0,
  answer text,
  joined_at timestamptz not null default now(),
  primary key (room_id, user_id)
);
create index live_room_players_user_idx on app_private.live_room_players(user_id, room_id);
alter table app_private.live_room_questions enable row level security;
alter table app_private.live_rooms enable row level security;
alter table app_private.live_room_players enable row level security;
revoke all on app_private.live_room_questions, app_private.live_rooms, app_private.live_room_players from public, anon, authenticated;

create function public.live_room_command(p_action text, p_payload jsonb default '{}'::jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_room app_private.live_rooms%rowtype;
  v_player app_private.live_room_players%rowtype;
  v_name text;
  v_mode text;
  v_difficulty text;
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
  if p_action in ('create_room', 'join_room') then
    v_name := btrim(coalesce(p_payload->>'name', ''));
    if char_length(v_name) not between 2 and 24 then
      raise exception 'Enter a player name from 2 to 24 characters.' using errcode='22023';
    end if;
  end if;
  if p_action = 'create_room' then
    v_mode := p_payload->>'mode';
    v_difficulty := p_payload->>'difficulty';
    if v_mode not in ('bible-trivia','who-am-i') or v_difficulty not in ('easy','medium','hard') then
      raise exception 'Choose a game and difficulty.' using errcode='22023';
    end if;
    if (select count(*) from app_private.live_rooms where host_id=v_user and created_at>v_now-interval '1 minute') >= 3 then
      raise exception 'Please wait before creating another room.' using errcode='22023';
    end if;
    select jsonb_agg(content) into v_deck from (
      select content from app_private.live_room_questions
      where mode=v_mode and difficulty=v_difficulty order by random() limit 10
    ) picked;
    if jsonb_array_length(coalesce(v_deck,'[]'::jsonb)) < 10 then
      raise exception 'This game needs more questions.' using errcode='22023';
    end if;
    insert into app_private.live_rooms(code,host_id,mode,difficulty,deck)
    values (upper(substr(md5(gen_random_uuid()::text),1,12)),v_user,v_mode,v_difficulty,v_deck)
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
      if v_room.round_index >= 10 then
        update app_private.live_rooms set status='completed',round_index=11 where id=v_room.id;
      else
        update app_private.live_rooms set status='question_open',round_index=round_index+1,
          deadline_at=v_now+interval '20 seconds',reveal_at=null where id=v_room.id;
        update app_private.live_room_players set answer=null where room_id=v_room.id;
      end if;
    end if;
    if p_action='ready' then
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      update app_private.live_room_players set ready=not ready where room_id=v_room.id and user_id=v_user;
    elsif p_action='start_room' then
      if v_room.host_id <> v_user then raise exception 'Only the host can start.' using errcode='28000'; end if;
      if v_room.status <> 'lobby' then raise exception 'This game has already started.' using errcode='22023'; end if;
      if (select count(*) from app_private.live_room_players where room_id=v_room.id) < 2 or
         exists (select 1 from app_private.live_room_players where room_id=v_room.id and not ready) then
        raise exception 'At least two players must join and everyone must be ready.' using errcode='22023';
      end if;
      update app_private.live_rooms set status='question_open',deadline_at=v_now+interval '20 seconds' where id=v_room.id;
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
  v_question := v_room.deck->(least(v_room.round_index,10)-1);
  v_elapsed := greatest(0,20-ceil(extract(epoch from (v_room.deadline_at-v_now)))::integer);
  if v_mode is null then v_mode:=v_room.mode; end if;
  if v_room.mode='who-am-i' then
    v_clue_count := case
      when v_exposed then 3
      when v_room.difficulty='easy' then case when v_elapsed>=10 then 3 else 2 end
      when v_room.difficulty='medium' then case when v_elapsed>=13 then 3 when v_elapsed>=6 then 2 else 1 end
      else case when v_elapsed>=12 then 2 else 1 end end;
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
    'room_code',v_room.code,'host',v_room.host_id=v_user,'players',v_players,
    'question_count',10,'round_index',least(v_room.round_index,10),'prompt',v_prompt,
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
revoke all on function public.live_room_command(text,jsonb) from public, anon;
grant execute on function public.live_room_command(text,jsonb) to authenticated;

insert into app_private.live_room_questions(mode,difficulty,content) values
  ('bible-trivia','easy','{"prompt":"Who built the ark before the flood?","options":[{"id":"A","label":"Moses"},{"id":"B","label":"Noah"},{"id":"C","label":"Abraham"},{"id":"D","label":"Elijah"}],"answer":"B","reference":"Genesis 6:13-22","explanation":"God instructed Noah to build the ark."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"In which river was baby Moses placed in a basket?","options":[{"id":"A","label":"Jordan"},{"id":"B","label":"Nile"},{"id":"C","label":"Euphrates"},{"id":"D","label":"Tigris"}],"answer":"B","reference":"Exodus 2:1-5","explanation":"Moses was placed among the reeds by the Nile."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which sea did the Israelites cross after leaving Egypt?","options":[{"id":"A","label":"Dead Sea"},{"id":"B","label":"Sea of Galilee"},{"id":"C","label":"Red Sea"},{"id":"D","label":"Mediterranean Sea"}],"answer":"C","reference":"Exodus 14:21-22","explanation":"The waters of the Red Sea were divided for the Israelites."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who defeated Goliath with a sling and stone?","options":[{"id":"A","label":"Saul"},{"id":"B","label":"Jonathan"},{"id":"C","label":"David"},{"id":"D","label":"Samuel"}],"answer":"C","reference":"1 Samuel 17:48-50","explanation":"David struck Goliath with a stone from his sling."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which prophet was swallowed by a great fish?","options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Jonah"},{"id":"C","label":"Isaiah"},{"id":"D","label":"Jeremiah"}],"answer":"B","reference":"Jonah 1:17","explanation":"A great fish swallowed Jonah after he was thrown into the sea."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"At Cana, what did Jesus turn water into?","options":[{"id":"A","label":"Milk"},{"id":"B","label":"Oil"},{"id":"C","label":"Wine"},{"id":"D","label":"Honey"}],"answer":"C","reference":"John 2:1-11","explanation":"At the wedding in Cana, the water became wine."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"How many apostles did Jesus appoint?","options":[{"id":"A","label":"Seven"},{"id":"B","label":"Ten"},{"id":"C","label":"Twelve"},{"id":"D","label":"Fourteen"}],"answer":"C","reference":"Mark 3:13-19","explanation":"Jesus appointed twelve apostles."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which disciple denied knowing Jesus three times?","options":[{"id":"A","label":"John"},{"id":"B","label":"Peter"},{"id":"C","label":"Thomas"},{"id":"D","label":"Andrew"}],"answer":"B","reference":"Luke 22:54-62","explanation":"Peter denied Jesus three times before the rooster crowed."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who baptized Jesus in the Jordan River?","options":[{"id":"A","label":"Peter"},{"id":"B","label":"John the Baptist"},{"id":"C","label":"Philip"},{"id":"D","label":"James"}],"answer":"B","reference":"Matthew 3:13-17","explanation":"John the Baptist baptized Jesus in the Jordan."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who is named as the first man in Genesis?","options":[{"id":"A","label":"Abel"},{"id":"B","label":"Adam"},{"id":"C","label":"Noah"},{"id":"D","label":"Seth"}],"answer":"B","reference":"Genesis 2:7","explanation":"Genesis describes God forming Adam from the dust."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who is named as the first woman in Genesis?","options":[{"id":"A","label":"Sarah"},{"id":"B","label":"Rebekah"},{"id":"C","label":"Eve"},{"id":"D","label":"Rachel"}],"answer":"C","reference":"Genesis 2:21-23; 3:20","explanation":"Adam named his wife Eve."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who interpreted the dreams of Pharaoh in Egypt?","options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Moses"},{"id":"C","label":"Daniel"},{"id":"D","label":"Aaron"}],"answer":"A","reference":"Genesis 41:14-32","explanation":"Joseph explained the meaning of Pharaohs dreams."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which city walls fell after the Israelites marched around them?","options":[{"id":"A","label":"Jerusalem"},{"id":"B","label":"Jericho"},{"id":"C","label":"Bethlehem"},{"id":"D","label":"Nineveh"}],"answer":"B","reference":"Joshua 6:12-20","explanation":"The walls of Jericho fell after the final march and shout."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who was thrown into a den of lions?","options":[{"id":"A","label":"Daniel"},{"id":"B","label":"David"},{"id":"C","label":"Elisha"},{"id":"D","label":"Nehemiah"}],"answer":"A","reference":"Daniel 6:16-23","explanation":"Daniel was placed in the lions den and survived."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which three men were placed in the fiery furnace?","options":[{"id":"A","label":"Peter, James, and John"},{"id":"B","label":"Cain, Abel, and Seth"},{"id":"C","label":"Shadrach, Meshach, and Abednego"},{"id":"D","label":"Moses, Aaron, and Hur"}],"answer":"C","reference":"Daniel 3:19-27","explanation":"Shadrach, Meshach, and Abednego survived the furnace."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which queen visited Solomon to test his wisdom?","options":[{"id":"A","label":"Queen of Sheba"},{"id":"B","label":"Queen Esther"},{"id":"C","label":"Queen Vashti"},{"id":"D","label":"Queen Athaliah"}],"answer":"A","reference":"1 Kings 10:1-10","explanation":"The queen of Sheba came with questions for Solomon."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who led Israel after the death of Moses?","options":[{"id":"A","label":"Caleb"},{"id":"B","label":"Joshua"},{"id":"C","label":"Gideon"},{"id":"D","label":"Samuel"}],"answer":"B","reference":"Joshua 1:1-2","explanation":"God commissioned Joshua to lead the people after Moses."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"On which creation day were the sun, moon, and stars appointed?","options":[{"id":"A","label":"Second"},{"id":"B","label":"Third"},{"id":"C","label":"Fourth"},{"id":"D","label":"Sixth"}],"answer":"C","reference":"Genesis 1:14-19","explanation":"Genesis places the lights in the sky on the fourth day."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"What other name did Saul of Tarsus use?","options":[{"id":"A","label":"Peter"},{"id":"B","label":"Paul"},{"id":"C","label":"Barnabas"},{"id":"D","label":"Silas"}],"answer":"B","reference":"Acts 13:9","explanation":"Acts identifies Saul as also called Paul."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who climbed a sycamore tree to see Jesus?","options":[{"id":"A","label":"Nicodemus"},{"id":"B","label":"Zacchaeus"},{"id":"C","label":"Matthew"},{"id":"D","label":"Bartimaeus"}],"answer":"B","reference":"Luke 19:1-4","explanation":"Zacchaeus climbed the tree because he was short."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which sister sat at the feet of Jesus while Martha served?","options":[{"id":"A","label":"Mary"},{"id":"B","label":"Elizabeth"},{"id":"C","label":"Salome"},{"id":"D","label":"Joanna"}],"answer":"A","reference":"Luke 10:38-42","explanation":"Mary listened to Jesus while Martha was occupied with serving."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"In the parable, who helped the injured traveler on the road?","options":[{"id":"A","label":"A priest"},{"id":"B","label":"A Levite"},{"id":"C","label":"A Samaritan"},{"id":"D","label":"An innkeeper"}],"answer":"C","reference":"Luke 10:30-35","explanation":"The Samaritan stopped and cared for the injured man."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"What filled the disciples on the day of Pentecost?","options":[{"id":"A","label":"A cloud of darkness"},{"id":"B","label":"The Holy Spirit"},{"id":"C","label":"A flood"},{"id":"D","label":"A sandstorm"}],"answer":"B","reference":"Acts 2:1-4","explanation":"The disciples were filled with the Holy Spirit."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who received the stone tablets of the commandments?","options":[{"id":"A","label":"Aaron"},{"id":"B","label":"Joshua"},{"id":"C","label":"Moses"},{"id":"D","label":"Samuel"}],"answer":"C","reference":"Exodus 31:18","explanation":"The tablets were given to Moses on Mount Sinai."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Which judge had strength associated with his uncut hair?","options":[{"id":"A","label":"Gideon"},{"id":"B","label":"Samson"},{"id":"C","label":"Jephthah"},{"id":"D","label":"Deborah"}],"answer":"B","reference":"Judges 16:17-19","explanation":"Samson explained that his uncut hair was part of his Nazirite vow."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"In which town was Jesus born?","options":[{"id":"A","label":"Nazareth"},{"id":"B","label":"Capernaum"},{"id":"C","label":"Bethlehem"},{"id":"D","label":"Jericho"}],"answer":"C","reference":"Luke 2:4-7","explanation":"Jesus was born in Bethlehem."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who came to the tomb early and saw that its stone had been removed?","options":[{"id":"A","label":"Mary Magdalene"},{"id":"B","label":"Martha"},{"id":"C","label":"Lydia"},{"id":"D","label":"Priscilla"}],"answer":"A","reference":"John 20:1","explanation":"John records Mary Magdalene coming to the tomb early."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"How many barley loaves were available before the feeding of the five thousand?","options":[{"id":"A","label":"Two"},{"id":"B","label":"Five"},{"id":"C","label":"Seven"},{"id":"D","label":"Twelve"}],"answer":"B","reference":"John 6:8-13","explanation":"The boy had five barley loaves and two fish."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"What animal spoke to Balaam on the road?","options":[{"id":"A","label":"A camel"},{"id":"B","label":"A lion"},{"id":"C","label":"A donkey"},{"id":"D","label":"A sheep"}],"answer":"C","reference":"Numbers 22:21-30","explanation":"God opened the mouth of Balaams donkey."}'::jsonb),
  ('bible-trivia','easy','{"prompt":"Who sold his birthright for a meal?","options":[{"id":"A","label":"Jacob"},{"id":"B","label":"Esau"},{"id":"C","label":"Isaac"},{"id":"D","label":"Reuben"}],"answer":"B","reference":"Genesis 25:29-34","explanation":"Esau sold his birthright to Jacob for food."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Which prophet anointed David to become king?","options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Samuel"},{"id":"C","label":"Nathan"},{"id":"D","label":"Elisha"}],"answer":"B","reference":"1 Samuel 16:1–13","explanation":"Samuel anointed David at Bethlehem."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Who led the rebuilding of Jerusalem''s walls?","options":[{"id":"A","label":"Ezra"},{"id":"B","label":"Zerubbabel"},{"id":"C","label":"Nehemiah"},{"id":"D","label":"Josiah"}],"answer":"C","reference":"Nehemiah 2–6","explanation":"Nehemiah organized the work on the city walls."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Which king asked God for wisdom to govern his people?","options":[{"id":"A","label":"David"},{"id":"B","label":"Saul"},{"id":"C","label":"Solomon"},{"id":"D","label":"Hezekiah"}],"answer":"C","reference":"1 Kings 3:5–12","explanation":"Solomon requested an understanding heart."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Who married Ruth after acting as her family redeemer?","options":[{"id":"A","label":"Boaz"},{"id":"B","label":"Elimelech"},{"id":"C","label":"Obed"},{"id":"D","label":"Jesse"}],"answer":"A","reference":"Ruth 4:9–13","explanation":"Boaz married Ruth and became the father of Obed."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"What was Lydia''s trade when Paul met her in Philippi?","options":[{"id":"A","label":"Tentmaker"},{"id":"B","label":"Seller of purple cloth"},{"id":"C","label":"Potter"},{"id":"D","label":"Baker"}],"answer":"B","reference":"Acts 16:14","explanation":"Lydia sold purple goods."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Which prophet saw the Lord in the temple and answered a call to be sent?","options":[{"id":"A","label":"Isaiah"},{"id":"B","label":"Jeremiah"},{"id":"C","label":"Amos"},{"id":"D","label":"Hosea"}],"answer":"A","reference":"Isaiah 6:1–8","explanation":"Isaiah received his commission in a temple vision."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Which woman was Timothy''s mother?","options":[{"id":"A","label":"Lois"},{"id":"B","label":"Eunice"},{"id":"C","label":"Priscilla"},{"id":"D","label":"Lydia"}],"answer":"B","reference":"2 Timothy 1:5","explanation":"Eunice was Timothy''s mother; Lois was his grandmother."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Who guided the Ethiopian official to understand Isaiah and then baptized him?","options":[{"id":"A","label":"Peter"},{"id":"B","label":"Paul"},{"id":"C","label":"Philip"},{"id":"D","label":"Stephen"}],"answer":"C","reference":"Acts 8:26–39","explanation":"Philip explained the passage and baptized the official."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Which disciple was known for bringing his brother Simon to Jesus?","options":[{"id":"A","label":"Andrew"},{"id":"B","label":"James"},{"id":"C","label":"Thomas"},{"id":"D","label":"Philip"}],"answer":"A","reference":"John 1:40–42","explanation":"Andrew brought Simon Peter to Jesus."}'::jsonb),
  ('bible-trivia','medium','{"prompt":"Who was chosen to lead the people after Moses died?","options":[{"id":"A","label":"Aaron"},{"id":"B","label":"Caleb"},{"id":"C","label":"Joshua"},{"id":"D","label":"Gideon"}],"answer":"C","reference":"Joshua 1:1–2","explanation":"Joshua succeeded Moses as leader."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which judge made a vow that later involved his daughter?","options":[{"id":"A","label":"Gideon"},{"id":"B","label":"Jephthah"},{"id":"C","label":"Samson"},{"id":"D","label":"Ehud"}],"answer":"B","reference":"Judges 11:30–40","explanation":"Jephthah made a rash vow before battle."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which prophet saw a vision of a valley of dry bones?","options":[{"id":"A","label":"Ezekiel"},{"id":"B","label":"Daniel"},{"id":"C","label":"Zechariah"},{"id":"D","label":"Jeremiah"}],"answer":"A","reference":"Ezekiel 37:1–14","explanation":"Ezekiel received the vision of dry bones."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which king was told that fifteen years would be added to his life?","options":[{"id":"A","label":"Josiah"},{"id":"B","label":"Manasseh"},{"id":"C","label":"Hezekiah"},{"id":"D","label":"Uzziah"}],"answer":"C","reference":"2 Kings 20:1–6","explanation":"Hezekiah received fifteen more years."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Who was appointed to serve as Israel''s first high priest?","options":[{"id":"A","label":"Moses"},{"id":"B","label":"Aaron"},{"id":"C","label":"Eleazar"},{"id":"D","label":"Phinehas"}],"answer":"B","reference":"Exodus 28:1","explanation":"Aaron was called to serve as priest."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which silversmith stirred up opposition to Paul in Ephesus?","options":[{"id":"A","label":"Alexander"},{"id":"B","label":"Demetrius"},{"id":"C","label":"Tertullus"},{"id":"D","label":"Sceva"}],"answer":"B","reference":"Acts 19:23–27","explanation":"Demetrius was a silversmith whose trade was threatened."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"On which island did Paul arrive after a shipwreck?","options":[{"id":"A","label":"Crete"},{"id":"B","label":"Cyprus"},{"id":"C","label":"Malta"},{"id":"D","label":"Patmos"}],"answer":"C","reference":"Acts 28:1","explanation":"The survivors learned the island was Malta."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which couple explained God''s way more accurately to Apollos?","options":[{"id":"A","label":"Ananias and Sapphira"},{"id":"B","label":"Aquila and Priscilla"},{"id":"C","label":"Zechariah and Elizabeth"},{"id":"D","label":"Filemon and Apphia"}],"answer":"B","reference":"Acts 18:24–26","explanation":"Aquila and Priscilla taught Apollos privately."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which prophet confronted David after his actions toward Bathsheba and Uriah?","options":[{"id":"A","label":"Nathan"},{"id":"B","label":"Samuel"},{"id":"C","label":"Gad"},{"id":"D","label":"Ahijah"}],"answer":"A","reference":"2 Samuel 12:1–7","explanation":"Nathan told David a parable and confronted him."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Who was chosen to replace Judas among the twelve apostles?","options":[{"id":"A","label":"Barnabas"},{"id":"B","label":"Matthias"},{"id":"C","label":"Silas"},{"id":"D","label":"Stephen"}],"answer":"B","reference":"Acts 1:23–26","explanation":"Matthias was counted with the eleven apostles."}'::jsonb),
  ('bible-trivia','hard','{"prompt":"Which apostle was also called Didymus?","options":[{"id":"A","label":"Thomas"},{"id":"B","label":"Philip"},{"id":"C","label":"Bartholomew"},{"id":"D","label":"Andrew"}],"answer":"A","reference":"John 11:16","explanation":"Thomas was called Didymus, meaning twin."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I obeyed a warning before a great flood.","I built a huge vessel for my family and animals.","A rainbow marked God''s covenant after I left it."],"options":[{"id":"A","label":"Moses"},{"id":"B","label":"Noah"},{"id":"C","label":"Abraham"},{"id":"D","label":"Elijah"}],"answer":"B","reference":"Genesis 6–9","explanation":"Noah built the ark and survived the flood."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I was raised in Egypt, away from my birth family.","I saw a bush that burned without being consumed.","I led Israel out of Egypt."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Joshua"},{"id":"C","label":"Moses"},{"id":"D","label":"Aaron"}],"answer":"C","reference":"Exodus 2–14","explanation":"Moses led the exodus from Egypt."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["My brothers sold me away from home.","I explained dreams in a foreign court.","I became a ruler in Egypt under Pharaoh."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Daniel"},{"id":"C","label":"Benjamin"},{"id":"D","label":"Samuel"}],"answer":"A","reference":"Genesis 37–41","explanation":"Joseph interpreted Pharaoh''s dreams and governed Egypt."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I was the youngest son in my family.","I played music for a king.","I faced Goliath with a sling."],"options":[{"id":"A","label":"Saul"},{"id":"B","label":"Jonathan"},{"id":"C","label":"David"},{"id":"D","label":"Solomon"}],"answer":"C","reference":"1 Samuel 16–17","explanation":"David played for Saul and defeated Goliath."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I received a call to go to a distant city.","I fled by boat instead.","A great fish swallowed me."],"options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Jonah"},{"id":"C","label":"Isaiah"},{"id":"D","label":"Jeremiah"}],"answer":"B","reference":"Jonah 1–2","explanation":"Jonah fled from his mission to Nineveh."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I served in a foreign royal court.","I continued to pray despite a royal decree.","I survived a night among lions."],"options":[{"id":"A","label":"Daniel"},{"id":"B","label":"Nehemiah"},{"id":"C","label":"Ezra"},{"id":"D","label":"Elisha"}],"answer":"A","reference":"Daniel 6","explanation":"Daniel survived the lions'' den."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I was a tax collector.","I wanted to see Jesus as he passed through town.","I climbed a sycamore tree."],"options":[{"id":"A","label":"Matthew"},{"id":"B","label":"Zacchaeus"},{"id":"C","label":"Nicodemus"},{"id":"D","label":"Bartimaeus"}],"answer":"B","reference":"Luke 19:1–10","explanation":"Zacchaeus climbed a tree to see Jesus."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I was one of Jesus'' close disciples.","I stepped out of a boat toward Jesus.","Before the rooster crowed, I denied knowing him three times."],"options":[{"id":"A","label":"John"},{"id":"B","label":"Thomas"},{"id":"C","label":"Peter"},{"id":"D","label":"Andrew"}],"answer":"C","reference":"Matthew 14:28–31; Luke 22:54–62","explanation":"Peter walked on water briefly and later denied Jesus."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["My story is told in a book bearing my name.","I became queen in a foreign kingdom.","I risked approaching the king to help my people."],"options":[{"id":"A","label":"Ruth"},{"id":"B","label":"Deborah"},{"id":"C","label":"Esther"},{"id":"D","label":"Miriam"}],"answer":"C","reference":"Esther 2–7","explanation":"Esther approached the king on behalf of her people."}'::jsonb),
  ('who-am-i','easy','{"prompt":"Who am I?","clues":["I once persecuted followers of Jesus.","A bright encounter changed me on the road to Damascus.","I was also called Paul."],"options":[{"id":"A","label":"Saul of Tarsus"},{"id":"B","label":"Barnabas"},{"id":"C","label":"Silas"},{"id":"D","label":"Stephen"}],"answer":"A","reference":"Acts 9:1–19; 13:9","explanation":"Saul of Tarsus, also called Paul, met Jesus on the Damascus road."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I obeyed a warning before a great flood.","I built a huge vessel for my family and animals.","A rainbow marked God''s covenant after I left it."],"options":[{"id":"A","label":"Moses"},{"id":"B","label":"Noah"},{"id":"C","label":"Abraham"},{"id":"D","label":"Elijah"}],"answer":"B","reference":"Genesis 6–9","explanation":"Noah built the ark and survived the flood."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I was raised in Egypt, away from my birth family.","I saw a bush that burned without being consumed.","I led Israel out of Egypt."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Joshua"},{"id":"C","label":"Moses"},{"id":"D","label":"Aaron"}],"answer":"C","reference":"Exodus 2–14","explanation":"Moses led the exodus from Egypt."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["My brothers sold me away from home.","I explained dreams in a foreign court.","I became a ruler in Egypt under Pharaoh."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Daniel"},{"id":"C","label":"Benjamin"},{"id":"D","label":"Samuel"}],"answer":"A","reference":"Genesis 37–41","explanation":"Joseph interpreted Pharaoh''s dreams and governed Egypt."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I was the youngest son in my family.","I played music for a king.","I faced Goliath with a sling."],"options":[{"id":"A","label":"Saul"},{"id":"B","label":"Jonathan"},{"id":"C","label":"David"},{"id":"D","label":"Solomon"}],"answer":"C","reference":"1 Samuel 16–17","explanation":"David played for Saul and defeated Goliath."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I received a call to go to a distant city.","I fled by boat instead.","A great fish swallowed me."],"options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Jonah"},{"id":"C","label":"Isaiah"},{"id":"D","label":"Jeremiah"}],"answer":"B","reference":"Jonah 1–2","explanation":"Jonah fled from his mission to Nineveh."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I served in a foreign royal court.","I continued to pray despite a royal decree.","I survived a night among lions."],"options":[{"id":"A","label":"Daniel"},{"id":"B","label":"Nehemiah"},{"id":"C","label":"Ezra"},{"id":"D","label":"Elisha"}],"answer":"A","reference":"Daniel 6","explanation":"Daniel survived the lions'' den."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I was a tax collector.","I wanted to see Jesus as he passed through town.","I climbed a sycamore tree."],"options":[{"id":"A","label":"Matthew"},{"id":"B","label":"Zacchaeus"},{"id":"C","label":"Nicodemus"},{"id":"D","label":"Bartimaeus"}],"answer":"B","reference":"Luke 19:1–10","explanation":"Zacchaeus climbed a tree to see Jesus."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I was one of Jesus'' close disciples.","I stepped out of a boat toward Jesus.","Before the rooster crowed, I denied knowing him three times."],"options":[{"id":"A","label":"John"},{"id":"B","label":"Thomas"},{"id":"C","label":"Peter"},{"id":"D","label":"Andrew"}],"answer":"C","reference":"Matthew 14:28–31; Luke 22:54–62","explanation":"Peter walked on water briefly and later denied Jesus."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["My story is told in a book bearing my name.","I became queen in a foreign kingdom.","I risked approaching the king to help my people."],"options":[{"id":"A","label":"Ruth"},{"id":"B","label":"Deborah"},{"id":"C","label":"Esther"},{"id":"D","label":"Miriam"}],"answer":"C","reference":"Esther 2–7","explanation":"Esther approached the king on behalf of her people."}'::jsonb),
  ('who-am-i','medium','{"prompt":"Who am I?","clues":["I once persecuted followers of Jesus.","A bright encounter changed me on the road to Damascus.","I was also called Paul."],"options":[{"id":"A","label":"Saul of Tarsus"},{"id":"B","label":"Barnabas"},{"id":"C","label":"Silas"},{"id":"D","label":"Stephen"}],"answer":"A","reference":"Acts 9:1–19; 13:9","explanation":"Saul of Tarsus, also called Paul, met Jesus on the Damascus road."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I obeyed a warning before a great flood.","I built a huge vessel for my family and animals.","A rainbow marked God''s covenant after I left it."],"options":[{"id":"A","label":"Moses"},{"id":"B","label":"Noah"},{"id":"C","label":"Abraham"},{"id":"D","label":"Elijah"}],"answer":"B","reference":"Genesis 6–9","explanation":"Noah built the ark and survived the flood."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I was raised in Egypt, away from my birth family.","I saw a bush that burned without being consumed.","I led Israel out of Egypt."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Joshua"},{"id":"C","label":"Moses"},{"id":"D","label":"Aaron"}],"answer":"C","reference":"Exodus 2–14","explanation":"Moses led the exodus from Egypt."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["My brothers sold me away from home.","I explained dreams in a foreign court.","I became a ruler in Egypt under Pharaoh."],"options":[{"id":"A","label":"Joseph"},{"id":"B","label":"Daniel"},{"id":"C","label":"Benjamin"},{"id":"D","label":"Samuel"}],"answer":"A","reference":"Genesis 37–41","explanation":"Joseph interpreted Pharaoh''s dreams and governed Egypt."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I was the youngest son in my family.","I played music for a king.","I faced Goliath with a sling."],"options":[{"id":"A","label":"Saul"},{"id":"B","label":"Jonathan"},{"id":"C","label":"David"},{"id":"D","label":"Solomon"}],"answer":"C","reference":"1 Samuel 16–17","explanation":"David played for Saul and defeated Goliath."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I received a call to go to a distant city.","I fled by boat instead.","A great fish swallowed me."],"options":[{"id":"A","label":"Elijah"},{"id":"B","label":"Jonah"},{"id":"C","label":"Isaiah"},{"id":"D","label":"Jeremiah"}],"answer":"B","reference":"Jonah 1–2","explanation":"Jonah fled from his mission to Nineveh."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I served in a foreign royal court.","I continued to pray despite a royal decree.","I survived a night among lions."],"options":[{"id":"A","label":"Daniel"},{"id":"B","label":"Nehemiah"},{"id":"C","label":"Ezra"},{"id":"D","label":"Elisha"}],"answer":"A","reference":"Daniel 6","explanation":"Daniel survived the lions'' den."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I was a tax collector.","I wanted to see Jesus as he passed through town.","I climbed a sycamore tree."],"options":[{"id":"A","label":"Matthew"},{"id":"B","label":"Zacchaeus"},{"id":"C","label":"Nicodemus"},{"id":"D","label":"Bartimaeus"}],"answer":"B","reference":"Luke 19:1–10","explanation":"Zacchaeus climbed a tree to see Jesus."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I was one of Jesus'' close disciples.","I stepped out of a boat toward Jesus.","Before the rooster crowed, I denied knowing him three times."],"options":[{"id":"A","label":"John"},{"id":"B","label":"Thomas"},{"id":"C","label":"Peter"},{"id":"D","label":"Andrew"}],"answer":"C","reference":"Matthew 14:28–31; Luke 22:54–62","explanation":"Peter walked on water briefly and later denied Jesus."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["My story is told in a book bearing my name.","I became queen in a foreign kingdom.","I risked approaching the king to help my people."],"options":[{"id":"A","label":"Ruth"},{"id":"B","label":"Deborah"},{"id":"C","label":"Esther"},{"id":"D","label":"Miriam"}],"answer":"C","reference":"Esther 2–7","explanation":"Esther approached the king on behalf of her people."}'::jsonb),
  ('who-am-i','hard','{"prompt":"Who am I?","clues":["I once persecuted followers of Jesus.","A bright encounter changed me on the road to Damascus.","I was also called Paul."],"options":[{"id":"A","label":"Saul of Tarsus"},{"id":"B","label":"Barnabas"},{"id":"C","label":"Silas"},{"id":"D","label":"Stephen"}],"answer":"A","reference":"Acts 9:1–19; 13:9","explanation":"Saul of Tarsus, also called Paul, met Jesus on the Damascus road."}'::jsonb);
