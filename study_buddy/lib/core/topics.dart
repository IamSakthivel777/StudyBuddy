/// Built-in sample lessons. They drive the preview and can later become the
/// fallback question bank described in the spec.
class QuizQuestion {
  const QuizQuestion(this.text, this.options, this.answer, this.why);
  final String text;
  final List<String> options;
  final int answer;
  final String why;
}

class Topic {
  const Topic({
    required this.title,
    required this.subject,
    required this.question,
    required this.keywords,
    required this.hint,
    required this.steps,
    required this.simpler,
    required this.example,
    required this.cards,
    required this.quiz,
  });
  final String title, subject, question, hint, steps, simpler, example;
  final List<String> keywords;
  final List<(String, String)> cards;
  final List<QuizQuestion> quiz;
}

const topics = <Topic>[
  Topic(
    title: 'Photosynthesis',
    subject: 'Science',
    question: 'What is photosynthesis?',
    keywords: ['photosynthesis', 'plants make food', 'chlorophyll'],
    hint: 'Think about a plant in a sunny garden. It has no mouth, so how '
        'could it get food? What do its leaves catch all day?',
    steps: 'Step 1: Leaves catch sunlight with a green colour called '
        'chlorophyll.\n\n'
        'Step 2: Roots bring water up. Leaves take in carbon dioxide from '
        'the air.\n\n'
        'Step 3: The plant uses sunlight to turn water and carbon dioxide '
        'into sugar, which is its food.\n\n'
        'Step 4: It lets out oxygen.\n\n'
        'Answer: Photosynthesis is how plants make their own food using '
        'sunlight, water and carbon dioxide.',
    simpler: 'Plants cook their own food! The leaf is the kitchen, sunlight '
        'is the stove, and water and air are the ingredients.',
    example: 'Keep one potted plant near a window and another in a dark '
        'cupboard. After some days, the plant in the dark turns pale and '
        'weak, because without light it cannot make food.',
    cards: [
      ('Photosynthesis', 'How plants make food using sunlight'),
      ('Chlorophyll', 'The green colour in leaves that catches sunlight'),
      ('Which gas do plants give out in photosynthesis?', 'Oxygen'),
    ],
    quiz: [
      QuizQuestion(
          'Where does a plant make most of its food?',
          ['Roots', 'Leaves', 'Flowers', 'Seeds'],
          1,
          'Leaves have the most chlorophyll, so they make most of the food.'),
      QuizQuestion(
          'Which gas do plants take in to make food?',
          ['Oxygen', 'Nitrogen', 'Carbon dioxide', 'Helium'],
          2,
          'Plants use carbon dioxide from the air to make sugar.'),
      QuizQuestion(
          'What gives leaves their green colour?',
          ['Water', 'Chlorophyll', 'Sugar', 'Soil'],
          1,
          'Chlorophyll is green, and it catches sunlight.'),
      QuizQuestion(
          'Where does the energy for photosynthesis come from?',
          ['Sunlight', 'Soil', 'Wind', 'Rain'],
          0,
          'Sunlight gives the plant the energy to make food.'),
      QuizQuestion(
          'Which gas is given out during photosynthesis?',
          ['Carbon dioxide', 'Hydrogen', 'Oxygen', 'Smoke'],
          2,
          'Plants release oxygen, which we breathe.'),
    ],
  ),
  Topic(
    title: 'States of water',
    subject: 'Science',
    question: 'What are the three states of water?',
    keywords: ['states of water', 'ice', 'steam', 'water vapour'],
    hint: 'Think of a freezer, a tap and a boiling pot. What does water look '
        'like in each one?',
    steps: 'Step 1: In a freezer, water becomes ice. This is a solid.\n\n'
        'Step 2: From a tap, water flows. This is a liquid.\n\n'
        'Step 3: When water boils, it becomes water vapour. This is a gas.'
        '\n\n'
        'Answer: The three states are solid (ice), liquid (water) and gas '
        '(water vapour).',
    simpler: 'Water can be hard like ice, runny like a drink, or float away '
        'in the air as vapour. It is still water each time.',
    example: 'Leave an ice cube on a plate. It melts into liquid water. After '
        'many hours the plate is dry, because the water went into the air as '
        'vapour.',
    cards: [
      ('Solid water', 'Ice'),
      ('Evaporation', 'Liquid water turning into water vapour'),
      ('Melting', 'A solid turning into a liquid'),
    ],
    quiz: [
      QuizQuestion('What is solid water called?',
          ['Steam', 'Ice', 'Rain', 'Dew'], 1, 'Frozen water is ice.'),
      QuizQuestion(
          'At sea level, pure water boils at about…',
          ['0 °C', '37 °C', '50 °C', '100 °C'],
          3,
          'At sea level, pure water boils at about 100 °C.'),
      QuizQuestion(
          'Ice turning into water is called…',
          ['Melting', 'Freezing', 'Boiling', 'Condensing'],
          0,
          'A solid turning into a liquid is melting.'),
      QuizQuestion(
          'Wet clothes dry because water…',
          ['Freezes', 'Melts', 'Evaporates', 'Disappears forever'],
          2,
          'The water evaporates into the air as vapour.'),
      QuizQuestion(
          'Drops form outside a cold glass because of…',
          ['Leaking', 'Condensation', 'Melting', 'Boiling'],
          1,
          'Water vapour in the air cools on the glass and becomes liquid.'),
    ],
  ),
  Topic(
    title: 'Adding fractions',
    subject: 'Maths',
    question: 'What is 1/2 + 1/4?',
    keywords: ['fraction', '1/2', '1/4'],
    hint: 'Cut a dosa into 4 equal pieces. How many of those pieces make one '
        'half?',
    steps: 'Step 1: The bottom numbers are 2 and 4. Make them the same.\n\n'
        'Step 2: 1/2 is the same as 2/4.\n\n'
        'Step 3: Now add the top numbers: 2/4 + 1/4 = 3/4.\n\n'
        'Answer: 1/2 + 1/4 = 3/4',
    simpler: 'Half a dosa is 2 quarter pieces. Add 1 more quarter piece. Now '
        'you have 3 quarter pieces: 3/4.',
    example: 'Try 1/2 + 1/6. One half is 3/6. Then 3/6 + 1/6 = 4/6, which is '
        'the same as 2/3.',
    cards: [
      ('Numerator', 'The top number of a fraction'),
      ('Denominator', 'The bottom number of a fraction'),
      ('1/2 as quarters', '2/4'),
    ],
    quiz: [
      QuizQuestion('Which fraction is equal to 1/2?',
          ['1/4', '2/4', '3/4', '2/3'], 1, '2 out of 4 pieces is one half.'),
      QuizQuestion('What is 1/5 + 2/5?', ['3/10', '2/5', '3/5', '1/5'], 2,
          'The bottoms match, so add the tops: 1 + 2 = 3.'),
      QuizQuestion('What is 1/2 + 1/4?', ['2/6', '1/4', '2/4', '3/4'], 3,
          '1/2 is 2/4, and 2/4 + 1/4 = 3/4.'),
      QuizQuestion('In 3/8, what is the denominator?', ['3', '8', '11', '5'], 1,
          'The denominator is the bottom number.'),
      QuizQuestion('Which is the biggest?', ['1/2', '1/3', '1/4', '1/8'], 0,
          'Fewer equal pieces means each piece is bigger.'),
    ],
  ),
  Topic(
    title: 'Nouns',
    subject: 'English',
    question: 'What is a noun?',
    keywords: ['noun', 'naming word'],
    hint: 'Look around the room and name three things you can see. What kind '
        'of words did you just say?',
    steps: 'Step 1: A noun is a naming word.\n\n'
        'Step 2: It can name a person (teacher), a place (Madurai), a thing '
        '(pencil), an animal (goat) or an idea (kindness).\n\n'
        'Step 3: In "The boy kicked the ball", the nouns are boy and ball.'
        '\n\n'
        'Answer: A noun is a word that names a person, place, thing, animal '
        'or idea.',
    simpler: 'If it is a name for something, it is a noun. Bag, school and '
        'Meena are all nouns.',
    example: '"Meena reads a book in the library." The nouns are Meena, book '
        'and library. The word "reads" is an action, so it is a verb.',
    cards: [
      ('Noun', 'A word that names a person, place, thing, animal or idea'),
      ('Proper noun', 'The special name of one person or place, like Chennai'),
      ('Verb', 'An action or being word, like run or is'),
    ],
    quiz: [
      QuizQuestion('Which word is a noun?', ['Run', 'Table', 'Quickly', 'Blue'],
          1, 'Table names a thing.'),
      QuizQuestion(
          'Which one is a proper noun?',
          ['city', 'river', 'Chennai', 'girl'],
          2,
          'Chennai is the special name of one city.'),
      QuizQuestion('Find the noun: "The dog barked loudly."',
          ['The', 'dog', 'barked', 'loudly'], 1, 'Dog names an animal.'),
      QuizQuestion(
          'Which noun names a place?',
          ['School', 'Pencil', 'Doctor', 'Honesty'],
          0,
          'School names a place.'),
      QuizQuestion(
          'How does a proper noun begin?',
          [
            'With a number',
            'With a small letter',
            'With a capital letter',
            'With "the"'
          ],
          2,
          'Proper nouns start with a capital letter, like India.'),
    ],
  ),
];
