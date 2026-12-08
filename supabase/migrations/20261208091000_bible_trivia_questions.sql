-- Original paraphrase questions. No Bible translation text is reproduced.
-- Keep the game card Coming soon until the Phase 1 game loop is ready.
with input(prompt, a, b, c, d, correct, source_reference, explanation) as (
  values
  ('Who built the ark before the flood?', 'Moses', 'Noah', 'Abraham', 'Elijah', 'B', 'Genesis 6:13-22', 'God instructed Noah to build the ark.'),
  ('In which river was baby Moses placed in a basket?', 'Jordan', 'Nile', 'Euphrates', 'Tigris', 'B', 'Exodus 2:1-5', 'Moses was placed among the reeds by the Nile.'),
  ('Which sea did the Israelites cross after leaving Egypt?', 'Dead Sea', 'Sea of Galilee', 'Red Sea', 'Mediterranean Sea', 'C', 'Exodus 14:21-22', 'The waters of the Red Sea were divided for the Israelites.'),
  ('Who defeated Goliath with a sling and stone?', 'Saul', 'Jonathan', 'David', 'Samuel', 'C', '1 Samuel 17:48-50', 'David struck Goliath with a stone from his sling.'),
  ('Which prophet was swallowed by a great fish?', 'Elijah', 'Jonah', 'Isaiah', 'Jeremiah', 'B', 'Jonah 1:17', 'A great fish swallowed Jonah after he was thrown into the sea.'),
  ('At Cana, what did Jesus turn water into?', 'Milk', 'Oil', 'Wine', 'Honey', 'C', 'John 2:1-11', 'At the wedding in Cana, the water became wine.'),
  ('How many apostles did Jesus appoint?', 'Seven', 'Ten', 'Twelve', 'Fourteen', 'C', 'Mark 3:13-19', 'Jesus appointed twelve apostles.'),
  ('Which disciple denied knowing Jesus three times?', 'John', 'Peter', 'Thomas', 'Andrew', 'B', 'Luke 22:54-62', 'Peter denied Jesus three times before the rooster crowed.'),
  ('Who baptized Jesus in the Jordan River?', 'Peter', 'John the Baptist', 'Philip', 'James', 'B', 'Matthew 3:13-17', 'John the Baptist baptized Jesus in the Jordan.'),
  ('Who is named as the first man in Genesis?', 'Abel', 'Adam', 'Noah', 'Seth', 'B', 'Genesis 2:7', 'Genesis describes God forming Adam from the dust.'),
  ('Who is named as the first woman in Genesis?', 'Sarah', 'Rebekah', 'Eve', 'Rachel', 'C', 'Genesis 2:21-23; 3:20', 'Adam named his wife Eve.'),
  ('Who interpreted the dreams of Pharaoh in Egypt?', 'Joseph', 'Moses', 'Daniel', 'Aaron', 'A', 'Genesis 41:14-32', 'Joseph explained the meaning of Pharaoh''s dreams.'),
  ('Which city walls fell after the Israelites marched around them?', 'Jerusalem', 'Jericho', 'Bethlehem', 'Nineveh', 'B', 'Joshua 6:12-20', 'The walls of Jericho fell after the final march and shout.'),
  ('Who was thrown into a den of lions?', 'Daniel', 'David', 'Elisha', 'Nehemiah', 'A', 'Daniel 6:16-23', 'Daniel was placed in the lions'' den and survived.'),
  ('Which three men were placed in the fiery furnace?', 'Peter, James, and John', 'Cain, Abel, and Seth', 'Shadrach, Meshach, and Abednego', 'Moses, Aaron, and Hur', 'C', 'Daniel 3:19-27', 'Shadrach, Meshach, and Abednego survived the furnace.'),
  ('Which queen visited Solomon to test his wisdom?', 'Queen of Sheba', 'Queen Esther', 'Queen Vashti', 'Queen Athaliah', 'A', '1 Kings 10:1-10', 'The queen of Sheba came with questions for Solomon.'),
  ('Who led Israel after the death of Moses?', 'Caleb', 'Joshua', 'Gideon', 'Samuel', 'B', 'Joshua 1:1-2', 'God commissioned Joshua to lead the people after Moses.'),
  ('On which creation day were the sun, moon, and stars appointed?', 'Second', 'Third', 'Fourth', 'Sixth', 'C', 'Genesis 1:14-19', 'Genesis places the lights in the sky on the fourth day.'),
  ('What other name did Saul of Tarsus use?', 'Peter', 'Paul', 'Barnabas', 'Silas', 'B', 'Acts 13:9', 'Acts identifies Saul as also called Paul.'),
  ('Who climbed a sycamore tree to see Jesus?', 'Nicodemus', 'Zacchaeus', 'Matthew', 'Bartimaeus', 'B', 'Luke 19:1-4', 'Zacchaeus climbed the tree because he was short.'),
  ('Which sister sat at the feet of Jesus while Martha served?', 'Mary', 'Elizabeth', 'Salome', 'Joanna', 'A', 'Luke 10:38-42', 'Mary listened to Jesus while Martha was occupied with serving.'),
  ('In the parable, who helped the injured traveler on the road?', 'A priest', 'A Levite', 'A Samaritan', 'An innkeeper', 'C', 'Luke 10:30-35', 'The Samaritan stopped and cared for the injured man.'),
  ('What filled the disciples on the day of Pentecost?', 'A cloud of darkness', 'The Holy Spirit', 'A flood', 'A sandstorm', 'B', 'Acts 2:1-4', 'The disciples were filled with the Holy Spirit.'),
  ('Who received the stone tablets of the commandments?', 'Aaron', 'Joshua', 'Moses', 'Samuel', 'C', 'Exodus 31:18', 'The tablets were given to Moses on Mount Sinai.'),
  ('Which judge had strength associated with his uncut hair?', 'Gideon', 'Samson', 'Jephthah', 'Deborah', 'B', 'Judges 16:17-19', 'Samson explained that his uncut hair was part of his Nazirite vow.'),
  ('In which town was Jesus born?', 'Nazareth', 'Capernaum', 'Bethlehem', 'Jericho', 'C', 'Luke 2:4-7', 'Jesus was born in Bethlehem.'),
  ('Who came to the tomb early and saw that its stone had been removed?', 'Mary Magdalene', 'Martha', 'Lydia', 'Priscilla', 'A', 'John 20:1', 'John records Mary Magdalene coming to the tomb early.'),
  ('How many barley loaves were available before the feeding of the five thousand?', 'Two', 'Five', 'Seven', 'Twelve', 'B', 'John 6:8-13', 'The boy had five barley loaves and two fish.'),
  ('What animal spoke to Balaam on the road?', 'A camel', 'A lion', 'A donkey', 'A sheep', 'C', 'Numbers 22:21-30', 'God opened the mouth of Balaam''s donkey.'),
  ('Who sold his birthright for a meal?', 'Jacob', 'Esau', 'Isaac', 'Reuben', 'B', 'Genesis 25:29-34', 'Esau sold his birthright to Jacob for food.')
), inserted as (
  insert into public.question_revisions
    (question_id, game_id, revision, status, prompt, options_json, source_reference, translation_code, content_license_note, difficulty)
  select gen_random_uuid(), g.id, 1, 'reviewed', i.prompt,
    jsonb_build_array(
      jsonb_build_object('id', 'A', 'label', i.a),
      jsonb_build_object('id', 'B', 'label', i.b),
      jsonb_build_object('id', 'C', 'label', i.c),
      jsonb_build_object('id', 'D', 'label', i.d)
    ),
    i.source_reference, null, 'Original paraphrase; no verse text reproduced.', 'easy'
  from input i cross join public.games g where g.slug = 'bible-trivia'
  returning id, prompt
)
insert into public.answer_keys (question_revision_id, correct_option_id, explanation)
select q.id, i.correct, i.explanation from inserted q join input i on i.prompt = q.prompt;
