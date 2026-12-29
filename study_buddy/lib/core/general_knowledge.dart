import 'dart:math';

import 'topics.dart';

/// (question, right answer, three wrong answers, why). Only facts that do not
/// change from year to year.
const _facts = <(String, String, List<String>, String)>[
  // Tamil Nadu
  (
    'What is the state animal of Tamil Nadu?',
    'Nilgiri tahr',
    ['Tiger', 'Elephant', 'Spotted deer'],
    'The Nilgiri tahr is a wild mountain goat. In Tamil it is called varaiyaadu.'
  ),
  (
    'What is the state tree of Tamil Nadu?',
    'Palmyra palm',
    ['Banyan', 'Neem', 'Mango'],
    'The palmyra palm gives fruit, leaves and palm sugar. Old Tamil books were written on its leaves.'
  ),
  (
    'What is the state bird of Tamil Nadu?',
    'Emerald dove',
    ['Peacock', 'Parrot', 'Crow'],
    'The emerald dove has bright green wings. The peacock is the national bird.'
  ),
  (
    'Which city was once called Madras?',
    'Chennai',
    ['Madurai', 'Salem', 'Coimbatore'],
    'Madras was officially renamed Chennai in 1996.'
  ),
  (
    'Who built the big temple in Thanjavur?',
    'Raja Raja Chola I',
    ['Ashoka', 'Akbar', 'Shivaji'],
    'Raja Raja Chola I finished the Brihadisvara temple about 1,000 years ago.'
  ),
  (
    'In which city is the Meenakshi Amman temple?',
    'Madurai',
    ['Chennai', 'Tiruchirappalli', 'Vellore'],
    'The temple stands in the middle of the old city of Madurai.'
  ),
  (
    'Which hill town is known as the Queen of Hill Stations?',
    'Ooty',
    ['Hosur', 'Karur', 'Erode'],
    'Ooty is in the Nilgiri hills. Its mountain railway is a World Heritage Site.'
  ),
  (
    'How many kurals are in the Thirukkural?',
    '1330',
    ['100', '500', '2000'],
    'There are 133 chapters with 10 kurals each. 133 × 10 = 1330.'
  ),
  (
    'At which place do three seas meet in Tamil Nadu?',
    'Kanniyakumari',
    ['Chennai', 'Nagapattinam', 'Thoothukudi'],
    'The Bay of Bengal, the Arabian Sea and the Indian Ocean meet there.'
  ),
  (
    'Which sport is linked with the Pongal festival?',
    'Jallikattu',
    ['Cricket', 'Hockey', 'Chess'],
    'In jallikattu, players try to hold on to the hump of a running bull.'
  ),
  (
    'Which harvest festival do Tamil people celebrate in January?',
    'Pongal',
    ['Onam', 'Holi', 'Baisakhi'],
    'Pongal thanks the Sun, the rain and the farm animals for the harvest.'
  ),
  (
    'Which poet is called Mahakavi?',
    'Subramania Bharati',
    ['Kabir', 'Tulsidas', 'Mirza Ghalib'],
    'Bharati wrote songs about freedom and equality for everyone.'
  ),
  // India
  (
    'What is the capital of India?',
    'New Delhi',
    ['Mumbai', 'Kolkata', 'Chennai'],
    'Parliament and the President\'s house are in New Delhi.'
  ),
  (
    'What is the national animal of India?',
    'Tiger',
    ['Lion', 'Elephant', 'Leopard'],
    'The Bengal tiger became the national animal in 1973.'
  ),
  (
    'What is the national bird of India?',
    'Peacock',
    ['Parrot', 'Sparrow', 'Eagle'],
    'The Indian peacock was chosen in 1963.'
  ),
  (
    'What is the national flower of India?',
    'Lotus',
    ['Rose', 'Jasmine', 'Sunflower'],
    'The lotus grows in muddy water but its flower stays clean.'
  ),
  (
    'How many spokes are in the wheel on our flag?',
    '24',
    ['12', '20', '30'],
    'The wheel is the Ashoka Chakra. It has 24 spokes.'
  ),
  (
    'Who wrote our national anthem?',
    'Rabindranath Tagore',
    ['Mahatma Gandhi', 'Subramania Bharati', 'Sarojini Naidu'],
    'Tagore wrote Jana Gana Mana. He also won the Nobel Prize for his poems.'
  ),
  (
    'When is Independence Day?',
    '15 August',
    ['26 January', '2 October', '14 November'],
    'India became free on 15 August 1947.'
  ),
  (
    'What do we celebrate on 26 January?',
    'Republic Day',
    ['Independence Day', "Children's Day", "Teachers' Day"],
    'Our Constitution came into force on 26 January 1950.'
  ),
  (
    "On whose birthday is Children's Day in India?",
    'Jawaharlal Nehru',
    ['Mahatma Gandhi', 'A. P. J. Abdul Kalam', 'B. R. Ambedkar'],
    "Children's Day is on 14 November, the birthday of our first Prime Minister."
  ),
  (
    'Who led the team that wrote the first draft of our Constitution?',
    'B. R. Ambedkar',
    ['Bhagat Singh', 'C. V. Raman', 'Rabindranath Tagore'],
    'Dr. Ambedkar was the head of the Drafting Committee.'
  ),
  (
    'Which President was called the Missile Man of India?',
    'A. P. J. Abdul Kalam',
    ['Rajendra Prasad', 'Zakir Husain', 'Pratibha Patil'],
    'Dr. Kalam was a scientist from Rameswaram in Tamil Nadu.'
  ),
  (
    'In which city is the Taj Mahal?',
    'Agra',
    ['Delhi', 'Jaipur', 'Lucknow'],
    'Shah Jahan built it beside the Yamuna river in memory of his wife Mumtaz Mahal.'
  ),
  (
    'Which was the first Indian spacecraft to go to the Moon?',
    'Chandrayaan-1',
    ['Aryabhata', 'Mangalyaan', 'INSAT-1A'],
    'Chandrayaan-1 was launched in 2008 and helped to find water on the Moon.'
  ),
  // World
  (
    'Which is the largest ocean?',
    'Pacific Ocean',
    ['Indian Ocean', 'Atlantic Ocean', 'Arctic Ocean'],
    'The Pacific covers about one third of the Earth.'
  ),
  (
    'How many continents are there?',
    '7',
    ['5', '6', '9'],
    'Asia, Africa, North America, South America, Antarctica, Europe and Australia.'
  ),
  (
    'Which is the largest continent?',
    'Asia',
    ['Africa', 'Europe', 'Australia'],
    'Asia is the largest, and India is in Asia.'
  ),
  (
    'Which is the highest mountain above sea level?',
    'Mount Everest',
    ['K2', 'Nanda Devi', 'Kilimanjaro'],
    'Everest is about 8,849 metres high. It is in the Himalayas.'
  ),
  (
    'Which is the largest hot desert?',
    'Sahara',
    ['Thar', 'Gobi', 'Kalahari'],
    'The Sahara is in the north of Africa.'
  ),
  (
    'In which country are the pyramids of Giza?',
    'Egypt',
    ['India', 'Greece', 'Mexico'],
    'They were built as tombs for kings about 4,500 years ago.'
  ),
  (
    'What is the capital of Japan?',
    'Tokyo',
    ['Beijing', 'Seoul', 'Bangkok'],
    'Tokyo is one of the biggest cities in the world.'
  ),
  (
    'Which country gave the Statue of Liberty to the United States?',
    'France',
    ['Italy', 'Spain', 'Germany'],
    'It was a gift of friendship and opened in New York in 1886.'
  ),
  (
    'What is the smallest country in the world?',
    'Vatican City',
    ['Sri Lanka', 'Nepal', 'Singapore'],
    'It is inside the city of Rome. You can walk across it.'
  ),
  // Space
  (
    'Which is the largest planet in our solar system?',
    'Jupiter',
    ['Earth', 'Saturn', 'Mars'],
    'More than 1,000 Earths could fit inside Jupiter.'
  ),
  (
    'Which planet is closest to the Sun?',
    'Mercury',
    ['Venus', 'Earth', 'Mars'],
    'Mercury goes round the Sun in only 88 days.'
  ),
  (
    'Which planet is called the Red Planet?',
    'Mars',
    ['Venus', 'Jupiter', 'Neptune'],
    'Mars looks red because its soil has rusty iron.'
  ),
  (
    'What is the Sun?',
    'A star',
    ['A planet', 'A moon', 'A comet'],
    'The Sun is the star closest to us. It gives us light and heat.'
  ),
  (
    'About how long does the Earth take to go round the Sun?',
    '365 days',
    ['24 hours', '30 days', '100 days'],
    'That is one year. The Earth turns once on itself in a day.'
  ),
  (
    'Who was the first person to walk on the Moon?',
    'Neil Armstrong',
    ['Yuri Gagarin', 'Rakesh Sharma', 'Buzz Aldrin'],
    'He stepped on the Moon in July 1969.'
  ),
  (
    'Who was the first Indian to go to space?',
    'Rakesh Sharma',
    ['Kalpana Chawla', 'Vikram Sarabhai', 'C. V. Raman'],
    'Rakesh Sharma went to space in 1984.'
  ),
  // Science
  (
    'Why do we see lightning before we hear thunder?',
    'Light is faster than sound',
    ['Lightning is closer', 'Thunder starts later', 'Our ears are slow'],
    'Both start together, but light travels much faster and reaches us first.'
  ),
  (
    'Why does ice float on water?',
    'It is lighter for its size',
    ['It is cold', 'It is hard', 'It has salt'],
    'Water expands when it freezes, so the same amount takes up more space.'
  ),
  (
    'Why do we feel cooler when sweat dries?',
    'Sweat takes heat from the skin',
    ['Sweat is icy', 'The Sun goes away', 'The skin gets thicker'],
    'Water needs heat to evaporate. Sweat takes that heat from your skin.'
  ),
  (
    'Why is the sky blue in the daytime?',
    'Air scatters blue light',
    ['The sea colours it', 'Space is blue', 'Clouds are blue'],
    'Air scatters blue light from the Sun more than red light.'
  ),
  (
    'Why does the Moon seem to change shape?',
    'We see different lit parts',
    ['It melts', 'Clouds cut it', 'It grows and shrinks'],
    'As the Moon goes round the Earth, we see more or less of its sunny half.'
  ),
  (
    'Which gas do we need to breathe in to live?',
    'Oxygen',
    ['Carbon dioxide', 'Helium', 'Hydrogen'],
    'Our body uses oxygen to get energy from food.'
  ),
  (
    'How many bones does an adult have?',
    '206',
    ['106', '150', '350'],
    'Babies have more. Some bones join together as they grow.'
  ),
  (
    'Which is the largest organ of the body?',
    'Skin',
    ['Heart', 'Brain', 'Stomach'],
    'Your skin covers all of you and keeps germs out.'
  ),
  (
    'Who won the Nobel Prize for the Raman effect?',
    'C. V. Raman',
    ['Homi Bhabha', 'Srinivasa Ramanujan', 'Vikram Sarabhai'],
    'He won in 1930. He showed how light changes when it passes through things.'
  ),
  (
    'Which famous mathematician grew up in Kumbakonam?',
    'Srinivasa Ramanujan',
    ['Isaac Newton', 'Aryabhata', 'Albert Einstein'],
    'Ramanujan found thousands of results in maths, mostly by studying on his own.'
  ),
  (
    'What does a compass needle point to?',
    'North',
    ['The Sun', 'The nearest sea', 'The Moon'],
    'The Earth acts like a big magnet and turns the needle north and south.'
  ),
  // Nature
  (
    'Which is the largest animal in the world?',
    'Blue whale',
    ['Elephant', 'Giraffe', 'Shark'],
    'A blue whale can be about 30 metres long. That is as long as three buses.'
  ),
  (
    'Which is the fastest animal on land?',
    'Cheetah',
    ['Horse', 'Lion', 'Deer'],
    'A cheetah can run at about 100 kilometres an hour for a short time.'
  ),
  (
    'How many legs does a spider have?',
    '8',
    ['4', '6', '10'],
    'Spiders have 8 legs. Insects have 6, so a spider is not an insect.'
  ),
  (
    'Which is the largest bird?',
    'Ostrich',
    ['Peacock', 'Eagle', 'Penguin'],
    'An ostrich cannot fly, but it runs very fast.'
  ),
  (
    'Which of these is a mammal?',
    'Bat',
    ['Crow', 'Butterfly', 'Lizard'],
    'Bats fly, but they have fur and feed milk to their babies.'
  ),
  (
    'What do bees make from nectar?',
    'Honey',
    ['Milk', 'Silk', 'Sugar cane'],
    'Bees collect nectar from flowers and store honey in the hive.'
  ),
  // Sport and everyday
  (
    'How many players of one team are on the field in cricket?',
    '11',
    ['7', '9', '15'],
    'Each team has 11 players. Football also has 11.'
  ),
  (
    'How many squares are on a chess board?',
    '64',
    ['32', '49', '100'],
    'There are 8 rows with 8 squares each. 8 × 8 = 64.'
  ),
  (
    'How often are the Summer Olympics planned?',
    'Every 4 years',
    ['Every year', 'Every 2 years', 'Every 10 years'],
    'Athletes from around the world meet every four years.'
  ),
  (
    'Who was the first chess grandmaster from India?',
    'Viswanathan Anand',
    ['Sachin Tendulkar', 'P. T. Usha', 'Dhyan Chand'],
    'Anand grew up in Chennai and became world champion five times.'
  ),
  (
    'How many colours do we name in a rainbow?',
    '7',
    ['3', '5', '10'],
    'Violet, indigo, blue, green, yellow, orange and red.'
  ),
];

final generalKnowledgeCount = _facts.length;

/// The options come in a mixed order, and the same [random] seed always gives
/// the same order.
QuizQuestion generalKnowledge(int i, Random random) {
  final (text, right, wrong, why) = _facts[i % _facts.length];
  final options = [right, ...wrong]..shuffle(random);
  return QuizQuestion(text, options, options.indexOf(right), why);
}

List<QuizQuestion> generalKnowledgeQuiz(int count, [Random? random]) {
  final r = random ?? Random();
  final order = [for (var i = 0; i < _facts.length; i++) i]..shuffle(r);
  return [for (final i in order.take(count)) generalKnowledge(i, r)];
}

const _common = {
  ...{'the', 'what', 'which', 'who', 'when', 'where', 'how', 'why', 'many'},
  ...{'and', 'for', 'are', 'was', 'did', 'does', 'our', 'you', 'can', 'tell'},
  ...{'from', 'with', 'that', 'this', 'about', 'there', 'called', 'most'},
};

Set<String> _words(String s) => {
      for (final m in RegExp('[a-z0-9]{3,}').allMatches(s.toLowerCase()))
        if (!_common.contains(m[0])) m[0]!.replaceFirst(RegExp(r's$'), ''),
    };

/// Checked facts that share at least two words with [question], best first.
/// They keep a small AI model from guessing.
List<String> factsAbout(String question) {
  final asked = _words(question);
  final found = <(int, String)>[];
  for (final (q, right, _, why) in _facts) {
    final score = _words('$q $right $why').intersection(asked).length;
    if (score >= 2) found.add((score, '$q $right. $why'));
  }
  found.sort((a, b) => b.$1.compareTo(a.$1));
  return [
    for (final f in found.take(2))
      if (f.$1 == found.first.$1) f.$2
  ];
}

String randomFact() => _facts[Random().nextInt(_facts.length)].$4;
