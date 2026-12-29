import 'dart:math';

import 'topics.dart';

const memorySets = <String, List<(String, String)>>{
  'Science words': [
    ('Roots', 'Take in water'),
    ('Chlorophyll', 'Green colour in leaves'),
    ('Heart', 'Pumps blood'),
    ('Lungs', 'Used for breathing'),
    ('Ice', 'Solid water'),
    ('Magnet', 'Attracts iron'),
    ('Skeleton', 'All the bones'),
    ('Thermometer', 'Measures temperature'),
  ],
  'State capitals': [
    ('Tamil Nadu', 'Chennai'),
    ('Karnataka', 'Bengaluru'),
    ('Telangana', 'Hyderabad'),
    ('Maharashtra', 'Mumbai'),
    ('West Bengal', 'Kolkata'),
    ('Rajasthan', 'Jaipur'),
    ('Gujarat', 'Gandhinagar'),
    ('Odisha', 'Bhubaneswar'),
  ],
  'Opposites': [
    ('Ancient', 'Modern'),
    ('Brave', 'Cowardly'),
    ('Shallow', 'Deep'),
    ('Generous', 'Selfish'),
    ('Arrive', 'Depart'),
    ('Victory', 'Defeat'),
    ('Rough', 'Smooth'),
    ('Expand', 'Shrink'),
  ],
};

const scrambleWords = <(String, String)>[
  ('PLANET', 'Earth is one of these'),
  ('TRIANGLE', 'A shape with three sides'),
  ('OXYGEN', 'The gas we need to breathe'),
  ('MAGNET', 'It pulls iron things'),
  ('LIBRARY', 'A place full of books'),
  ('FRACTION', 'A part of a whole, like 1/2'),
  ('MONSOON', 'The season that brings rain to India'),
  ('ANIMAL', 'A dog or a fish is one'),
  ('SHADOW', 'A dark shape made when light is blocked'),
  ('GRAVITY', 'It pulls things towards the Earth'),
  ('VOLCANO', 'A mountain that can pour out lava'),
  ('CIRCLE', 'A round shape'),
  ('FARMER', 'A person who grows food'),
  ('ENERGY', 'Food gives us this'),
];

QuizQuestion _tf(String text, bool isTrue, String why) =>
    QuizQuestion(text, const ['True', 'False'], isTrue ? 0 : 1, why);

final trueFalse = <QuizQuestion>[
  _tf('A spider is an insect.', false,
      'Insects have 6 legs. Spiders have 8, so they are arachnids.'),
  _tf('The Sun is a star.', true, 'It is the star closest to the Earth.'),
  _tf('A square is also a rectangle.', true,
      'It has four right angles, which is all a rectangle needs.'),
  _tf('Whales are fish.', false,
      'Whales are mammals. They breathe air and feed milk to their babies.'),
  _tf('Zero is an even number.', true, '0 can be divided by 2 exactly.'),
  _tf('Sound can travel through empty space.', false,
      'Sound needs something to travel through, like air or water.'),
  _tf('The Earth goes around the Sun.', true,
      'One trip takes about 365 days: a year.'),
  _tf('All metals are attracted to magnets.', false,
      'Iron is, but metals like copper and aluminium are not.'),
  _tf('1/3 is bigger than 1/2.', false,
      'Cutting into 3 makes smaller pieces than cutting into 2.'),
  _tf('Bats are mammals.', true, 'Bats have fur and feed their babies milk.'),
  _tf('The word "quickly" is an adverb.', true,
      'It tells us how something is done.'),
  _tf('India became independent in 1950.', false,
      'Independence was in 1947. India became a republic in 1950.'),
];

const sortSets = <String, Map<String, List<String>>>{
  'Living or not?': {
    'Living': ['Mango tree', 'Ant', 'Mushroom', 'Fish'],
    'Non-living': ['Stone', 'River', 'Bicycle', 'Cloud'],
  },
  'Noun or verb?': {
    'Noun': ['Teacher', 'Village', 'Happiness', 'Pencil'],
    'Verb': ['Write', 'Think', 'Carry', 'Become'],
  },
  'Solid, liquid or gas?': {
    'Solid': ['Wood', 'Ice', 'Salt'],
    'Liquid': ['Milk', 'Oil', 'Honey'],
    'Gas': ['Oxygen', 'Steam', 'Helium'],
  },
  'Prime or not?': {
    'Prime': ['2', '7', '13', '19'],
    'Not prime': ['1', '9', '15', '21'],
  },
};

/// A sum that suits the class, with four different choices.
QuizQuestion speedSum(int classLevel, Random r) {
  int pick(int lo, int hi) => lo + r.nextInt(hi - lo + 1);
  final int answer;
  final String text;
  final kind = r.nextInt(classLevel <= 2 ? 2 : 3);
  if (kind == 2) {
    final a = pick(2, classLevel <= 5 ? 10 : 15), b = pick(2, 10);
    answer = a * b;
    text = '$a × $b';
  } else {
    final top = classLevel <= 2 ? 10 : (classLevel <= 5 ? 50 : 100);
    final a = pick(1, top), b = pick(1, top);
    final big = max(a, b), small = min(a, b);
    answer = kind == 0 ? a + b : big - small;
    text = kind == 0 ? '$a + $b' : '$big − $small';
  }
  final options = <int>{answer};
  while (options.length < 4) {
    final o = answer + pick(-10, 10);
    if (o >= 0) options.add(o);
  }
  final list = options.toList()..shuffle(r);
  return QuizQuestion(text, [for (final o in list) '$o'], list.indexOf(answer),
      '$text = $answer');
}
