import 'dart:convert';
import 'dart:math';

import '../../data/ledger_database.dart';

/// IDs are stable across content updates. See docs/FACT_SOURCES.md.
const pipFacts = <String, String>{
  'mercury-solar': 'On Mercury, sunrise to sunrise takes about 176 Earth days. That’s roughly two Mercury years.',
  'mercury-spin': 'Mercury turns once on its axis in about 59 Earth days.',
  'venus-heat': 'Venus beats Mercury for hottest planet, even though Mercury is closer to the Sun.',
  'venus-spin': 'Venus takes about 243 Earth days to spin once. It finishes a trip around the Sun sooner.',
  'mars-sol': 'A Martian solar day is called a sol. A year on Mars lasts nearly 670 sols.',
  'mars-moons':
      'Mars has two potato-shaped moons. Their names are Phobos and Deimos.',
  'mars-tilt':
      'Mars has seasons. Its axis tilts about 25°, close to Earth’s 23.4°.',
  'jupiter-spin': 'Jupiter spins once in just under ten hours. It has the shortest day of any planet in our solar system.',
  'jupiter-clouds': 'Jupiter’s dark cloud stripes are called belts. The lighter ones are zones.',
  'jupiter-tilt':
      'Jupiter’s axis tilts only about 3°, so its seasons are mild.',
  'saturn-air': 'Most of Saturn is just two elements, hydrogen and helium.',
  'saturn-spin': 'Saturn takes about 10.7 hours to spin once. Only Jupiter spins faster among the planets.',
  'saturn-tilt': 'Saturn has seasons too. Its axis tilts nearly 27°.',
  'uranus-roll': 'Uranus looks like it rolls around the Sun on its side. Its axis tilts nearly 98°.',
  'uranus-year': 'One birthday on Uranus would take about 84 Earth years.',
  'uranus-spin': 'Venus and Uranus spin in the opposite direction to most planets in our solar system.',
  'neptune-year':
      'One trip around the Sun takes Neptune about 165 Earth years.',
  'neptune-pluto':
      'Pluto’s oval orbit sometimes brings it closer to the Sun than Neptune.',
  'neptune-triton':
      'Triton orbits Neptune in the opposite direction to the planet’s spin.',
  'earth-water': 'The ocean covers about 71% of Earth’s surface and holds around 97% of its water.',
  'earth-depth':
      'If you averaged the depth of Earth’s ocean, you’d get roughly 3.6 km.',
  'earth-volcano': 'Most volcanoes on Earth are hidden underwater.',
  'earth-field':
      'The solar wind stretches Earth’s magnetic field into a teardrop shape.',
  'earth-rotation': 'Relative to distant stars, Earth completes a turn in just under 24 hours.',
  'discount-stack': 'Two 20% discounts in a row save 36% overall. A ₹100 item falls to ₹80, then ₹64.',
  'discount-return': 'A price that drops 20% needs a 25% rise to get back to where it started.',
  'discount-swap': '16% of ₹25 and 25% of ₹16 both come to ₹4. You can swap the numbers in any percentage like this.',
  'discount-free': 'Buy two, get one free works out to a third off when all three items cost the same.',
  'discount-double': 'An extra 25% of product for the same price cuts the cost per gram by 20%.',
  'discount-half':
      'Half off the second item saves 25% on a pair of equally priced items.',
  'discount-order': 'A ₹50 coupon on ₹500 saves ₹5 more after a 10% discount than it does before it.',
  'discount-rise': 'Raise ₹100 by 10% and then cut it by 10%. You land at ₹99.',
  'discount-cap': 'With 15% off capped at ₹60, the discount stops growing once the bill reaches ₹400.',
  'split-paise': '₹100 split three ways needs one extra paise on one share. Three lots of ₹33.33 leave a paise behind.',
  'split-pizza': 'A 12-inch pizza has 44% more area than a 10-inch pizza. Diameter gets squared in the area formula.',
  'split-five':
      'Five friends can form ten different pairs. Count 4 + 3 + 2 + 1.',
  'split-teams': 'Six friends can split into two unnamed teams of three in ten different ways.',
  'split-chairs': 'Four friends can sit in a row in 24 different orders. Around an unmarked circular table, there are only six.',
  'split-socks': 'With socks in three colours, grabbing four guarantees at least one matching pair.',
  'split-coins': 'There are ten ways to make ₹10 using ₹1, ₹2 and ₹5 coins, if order doesn’t matter.',
  'math-square': 'The first ten odd numbers add up to 100. Each new odd number forms the next border of a square.',
  'math-nines':
      'Every multiple of nine has a digit sum that’s also divisible by nine.',
  'math-ones':
      '111 × 111 makes 12,321. The digits climb and then walk back down.',
  'math-clock': 'The hands of a standard clock line up 11 times in 12 hours.',
  'math-weeks': 'Four weeks make 28 days. A 365-day year has 13 of those blocks and one extra day.',
  'math-minute': 'A million seconds is just under 12 days. A billion seconds is about 31.7 years.',
  'math-paper': 'Fold a sheet perfectly in half ten times and the stack would have 1,024 layers.',
  'math-chess': 'A chessboard holds 204 squares when you count all sizes, including the whole board.',
  'math-calendar': 'Any seven consecutive dates in the same month add up to seven times the middle date.',
  'math-dice': 'Two fair dice have six ways to show a total of seven, but only one way to show twelve.',
  'math-triangle': 'Stack coins in ten rows with one more coin in each row, starting with one. You’ll need 55 coins.',
  'math-zero':
      'A lakh has five zeroes. A crore is a hundred lakhs, with seven zeroes.',
  'moon-distance': 'The Moon is usually about 385,000 kilometres away. That is almost ten trips around Earth’s equator.',
  'moon-far-side': 'We usually see the same face of the Moon because its spin matches its orbit. The far side was first photographed in 1959.',
  'moon-rocks': 'The Apollo crews returned with about 382 kg of lunar material. Scientists still study those samples.',
  'moon-air': 'The Moon has an incredibly sparse exosphere, so an astronaut cannot breathe there without equipment.',
  'sun-volume':
      'Roughly 1.3 million Earth-sized volumes could fit inside the Sun.',
  'sun-core': 'The centre of the Sun reaches around 15 million °C, hot enough for hydrogen nuclei to fuse.',
  'sun-corona': 'The Sun’s outer atmosphere can get much hotter than the visible layer underneath it.',
  'sun-name': 'The word solar comes from sol, the Latin name for the Sun.',
  'sun-neighbour': 'The closest star beyond our Sun is Proxima Centauri, just over four light-years away.',
  'comet-coma': 'A comet can be only a few kilometres wide but grow an envelope of gas and dust hundreds of thousands of kilometres across.',
  'comet-stardust':
      'NASA’s Stardust mission brought comet dust back to Earth in 2006.',
  'comet-impact': 'In 2005, a NASA spacecraft deliberately hit comet Tempel 1 to learn what was hidden below its surface.',
  'comet-names': 'Comets are commonly named after the people or instruments that discover them.',
  'water-rock': 'Groundwater can occupy tiny pores and cracks in rock, rather than just flowing through underground rivers.',
  'water-cloud':
      'Clouds form when water vapour condenses into droplets or ice particles.',
  'water-sun': 'Sunlight and gravity drive much of Earth’s water cycle: evaporation lifts water vapour, and gravity brings rain down.',
  'water-spring':
      'Water stored beneath the ground can emerge naturally as a spring.',
  'water-permafrost': 'Ground that stays at 0 °C or colder for at least two years is called permafrost.',
  'coral-animal': 'A coral reef is built by animals. Many of the coral structures you see are colonies of tiny individual polyps.',
  'coral-partnership': 'Many shallow-water corals host algae that share food produced using sunlight.',
  'coral-depth':
      'Some corals live far below the sunlit ocean, in cold and dark water.',
  'coral-skeleton': 'Stony coral polyps build mineral skeletons. Over generations these can form a reef.',
  'turtle-green': 'Green sea turtles get their name from their greenish internal fat, rather than their shell colour.',
  'turtle-hawksbill': 'A hawksbill turtle uses its pointed beak to reach food tucked into gaps in reefs.',
  'turtle-breath': 'Sea turtles breathe air, yet under natural conditions they can remain underwater for hours.',
  'turtle-arribada': 'Some sea turtles nest together in huge gatherings called arribadas, a Spanish word meaning arrivals.',
  'turtle-leatherback': 'Leatherback turtles have been recorded diving nearly 1,200 metres beneath the ocean surface.',
  'flamingo-colour': 'Flamingos get their pink and red colours through pigments in foods such as algae and tiny crustaceans.',
  'flamingo-beak': 'A flamingo’s beak acts like a sieve, separating small food particles from water.',
  'flamingo-nest': 'Flamingo parents build a mound of mud together and usually lay one egg in its hollow top.',
  'flamingo-night': 'Flamingos sometimes travel long distances at night.',
  'math-paper-size': 'Cut an A4 sheet in half across its long side and each half is A5. Both have nearly the same shape as the original.',
  'math-handshake': 'If ten people each shake hands with everyone else once, the group makes 45 handshakes.',
  'math-binary': 'Eight switches with two possible states each can represent 256 different patterns.',
  'math-cube': 'Doubling the side length of a cube makes its volume eight times as large.',
  'math-circle': 'The distance around a circle is about 3.14 times its diameter, whatever size the circle is.',
  'math-hexagon':
      'Six equilateral triangles placed point to point make a regular hexagon.',
  'math-angles': 'Walk all the way around a simple polygon and your signed turns add to a full 360° rotation.',
  'math-palindrome': 'The year 2002 reads identically from either direction. The next year with that property is 2112.',
  'math-birthday': 'In a group of 23 people, the chance of a shared birthday is over 50% if birthdays are equally likely and independent.',
  'math-cards': 'A standard 52-card deck can be arranged in roughly 8 × 10⁶⁷ different orders.',
  'math-factorial':
      'Five distinct books can be placed on a shelf in 120 different orders.',
  'math-median': 'The median of ₹10, ₹20 and ₹900 is ₹20. The average is ₹310, pulled upward by the large purchase.',
  'math-average-speed': 'Travelling 10 km at 10 km/h and 10 km at 20 km/h gives an average speed of about 13.3 km/h.',
  'math-litre': 'A litre of water fills a cube ten centimetres wide, ten centimetres tall and ten centimetres deep.',
  'money-fifty': 'Saving ₹50 every week adds up to ₹2,600 in 52 weeks.',
  'money-unit': 'A 500 g packet for ₹80 costs ₹160 per kg. A 750 g packet for ₹110 costs about ₹147 per kg.',
  'money-break-even': 'A ₹300 annual pass that saves ₹25 per use needs 12 uses just to recover its price.',
  'money-per-day':
      'A ₹900 monthly subscription works out to ₹30 per day in a 30-day month.',
  'money-split-percent': 'A 60–40 split of ₹455 gives shares of ₹273 and ₹182.',
  'money-price-compare': 'Paying ₹200 for 400 ml is the same unit price as paying ₹250 for 500 ml.',
  'money-change': 'A price of ₹349 followed by a 10% discount becomes ₹314.10.',
  'india-aryabhata-first': 'India’s first satellite, Aryabhata, left Earth on 19 April 1975 aboard a Soviet rocket.',
  'india-aryabhata-power': 'Aryabhata’s onboard power was rated at 46 watts, comparable to the power of an ordinary light bulb.',
  'india-aryabhata-orbit': 'Aryabhata stayed in orbit for almost 17 years before returning to the atmosphere in 1992.',
  'india-rohini': 'The Rohini RS-1 satellite reached space in July 1980 aboard India’s SLV-3 rocket.',
  'india-chandrayaan-one': 'India’s first mission to study the Moon from space launched aboard a PSLV rocket in October 2008.',
  'india-chandrayaan-instruments': 'Chandrayaan-1 carried eleven scientific instruments from India and international partners.',
  'india-chandrayaan-three': 'The Vikram lander touched down on the Moon on 23 August 2023 and deployed the Pragyan rover.',
  'india-chandrayaan-return': 'After delivering the Chandrayaan-3 lander, its propulsion module was moved from lunar orbit into an orbit around Earth.',
  'india-chandrayaan-shape': 'An instrument aboard Chandrayaan-3 looked back at Earth to help scientists learn how potentially habitable exoplanets might appear.',
  'india-mars-duration': 'India’s Mars Orbiter Mission sent data back for over eight years, greatly exceeding its planned initial mission duration.',
  'india-sarabhai': 'There is a lunar crater named after Vikram Sarabhai, the Indian space programme pioneer.',
  'india-thumba': 'India launched its first sounding rocket from Thumba in Kerala in November 1963.',
  'india-site': 'In 1975, an Indian satellite television education experiment used space technology to deliver educational broadcasts.',
  'heritage-ajanta': 'The oldest Buddhist caves at Ajanta were carved more than two thousand years ago.',
  'heritage-ajanta-cliff': 'Ajanta’s rock-cut halls and monasteries sit in a cliff above the Waghora River.',
  'heritage-ajanta-stairs':
      'Rock-cut stairways once connected the Ajanta caves to the river below.',
  'heritage-ellora': 'At Ellora, 34 rock-cut temples and monasteries line a stretch of basalt cliff about two kilometres long.',
  'heritage-ellora-traditions': 'Ellora includes monuments created for Buddhist, Hindu and Jain traditions.',
  'heritage-konark': 'The stone wheels on the Konark Sun Temple represent the chariot of Surya. There are 24 of them.',
  'heritage-konark-century': 'The Konark Sun Temple was constructed in the 13th century near the eastern coast of India.',
  'heritage-hampi': 'The ruins at Hampi preserve the former capital of the Vijayanagara empire.',
  'ceres-discovery': 'Giuseppe Piazzi first spotted Ceres in 1801, making it the first discovered object in the main asteroid belt.',
  'ceres-dawn': 'Ceres became the first dwarf planet visited by a spacecraft when Dawn reached it in 2015.',
  'ceres-year': 'A year on Ceres lasts about 4.6 Earth years, but it spins once every nine hours.',
  'ceres-light': 'Sunlight takes about 22 minutes to reach Ceres.',
  'pluto-name':
      'Pluto’s name was suggested by an English schoolgirl, Venetia Burney.',
  'pluto-heart': 'NASA’s New Horizons mission revealed a bright heart-shaped region on Pluto in 2015.',
  'pluto-noon': 'At midday on Pluto, sunlight is hundreds of times dimmer than sunlight at Earth’s midday.',
  'pluto-moons': 'Pluto is accompanied by five known moons, including the comparatively large Charon.',
  'panda-tail': 'A red panda’s long, bushy tail helps with balance in the trees and warmth in chilly weather.',
  'panda-smell':
      'Red pandas can investigate scents using the underside of their tongues.',
  'panda-first': 'The red panda was described by scientists before the giant panda received its name.',
  'panda-cub': 'Giant panda cubs are born tiny, blind and almost hairless, unlike their enormous furry parents.',
  'panda-relative': 'The giant panda’s closest living bear relative is the spectacled bear of South America.',
  'math-rectangle': 'A rectangle has two diagonals of equal length, even when its sides are very different.',
  'math-hex-binary': 'Two hexadecimal digits can express every possible eight-bit value, from 00 to FF.',
  'math-triangle-angles':
      'The three inner angles of a triangle on a flat sheet add to 180°.',
  'math-tessellation': 'Regular squares, equilateral triangles and regular hexagons can each tile a flat surface without leaving gaps.',
  'math-digit-pi': 'The decimal digits of pi never settle into a repeating pattern because pi is irrational.',
  'math-fractions': 'One half plus one third is five sixths. The denominators need a common multiple before you add the fractions.',
  'math-zero-product': 'If two ordinary real numbers multiply to zero, at least one of them must be zero.',
  'math-consecutive': 'The sum of any two consecutive integers is odd.',
  'math-two-prime': 'Two is the only even prime number. Every larger even number has two as a factor.',
  'math-digits': 'Any integer ending in 0 or 5 is divisible by five.',
  'math-difference-square':
      '49 × 51 is 2,499 because it equals 50 squared minus 1.',
  'math-percent-point': 'A change from 10% to 15% is an increase of five percentage points, or a 50% relative increase.',
  'math-logarithm': 'A logarithm asks how many times a base must be multiplied by itself to produce a number.',
  'math-probability': 'Two independent fair coin tosses have a 75% chance of showing at least one head.',
  'math-dice-double': 'With two fair six-sided dice, the probability of rolling matching numbers is one in six.',
  'math-grid': 'There are six shortest paths across a two-by-two grid if you only move up or right.',
  'math-lcm': 'A three-day habit and a four-day habit that start together coincide again after 12 days.',
  'math-ratio': 'Mixing one part juice with three parts water gives a drink that is one quarter juice.',
  'math-symmetry': 'A regular pentagon has five lines of reflection symmetry.',
  'math-pyramid':
      'A square pyramid has five faces, eight edges and five vertices.',
  'math-euler': 'For a cube, eight vertices minus twelve edges plus six faces equals two.',
  'math-polygons': 'A hexagon has nine diagonals: each corner connects diagonally to three others, and each diagonal is counted twice.',
  'math-scale': 'A drawing at 1:100 scale depicts a real one-metre length as one centimetre on paper.',
  'math-square-area':
      'A square with perimeter 20 metres encloses 25 square metres.',
  'math-kilometre': 'One kilometre equals one million millimetres.',
  'money-discount-tax': 'A 10% discount on ₹1,000 followed by an illustrative 5% tax produces a final bill of ₹945.',
  'money-fees': 'A ₹30 delivery charge adds 15% to a ₹200 order before any other charges.',
  'money-cash-round': '₹19.98 is two paise short of ₹20. Small differences stay exact when amounts are stored in paise.',
  'money-annual': '₹149 per month for a year totals ₹1,788.',
  'money-refund':
      'If a ₹600 purchase is partially refunded by ₹150, the net cost is ₹450.',
  'money-travel':
      'A twenty-trip pass costing ₹500 is ₹25 per trip if every trip is used.',
  'money-workout': 'If two identical items cost ₹230 together, the effective price per item is ₹115.',
  'carbon-forms': 'Pencil graphite and diamond are both made of carbon. Their atoms are arranged differently, giving them very different properties.',
  'carbon-graphene':
      'Graphene consists of a sheet of carbon atoms only one atom thick.',
  'carbon-fibre': 'Carbon fibre is strong for its weight, which is why it appears in everything from fishing rods to aircraft.',
  'carbon-burn': 'In 1796, Smithson Tennant showed that burning diamond produced carbon dioxide, establishing that diamond is carbon.',
  'carbon-density': 'Diamond is much denser than graphite: about 3.5 versus 2.2 grams per cubic centimetre.',
  'silicon-crust': 'More than a quarter of Earth’s crust by mass is silicon, mainly locked into minerals.',
  'silicon-diatoms': 'Microscopic algae known as diatoms build their cell walls out of silica, the same basic compound found in quartz.',
  'silicon-chips': 'Even a tiny amount of deliberately added impurity can change how silicon conducts electricity in a computer chip.',
  'silicon-phytolith': 'Some plants contain tiny silica particles called phytoliths that can survive long after the plant decays.',
  'silicon-sealant': 'Silicone sealant and computer-grade silicon are related materials with very different structures and uses.',
  'helium-discovery': 'Helium was identified in sunlight before scientists confirmed its presence on Earth. One of the key solar observations took place in India in 1868.',
  'helium-name':
      'Helium takes its name from Helios, the ancient Greek Sun deity.',
  'helium-cold': 'Helium boils at about 4.2 kelvin at ordinary atmospheric pressure, just above absolute zero.',
  'helium-magnets': 'Liquid helium helps cool superconducting magnets in particle accelerators and many MRI machines.',
  'helium-source': 'Most commercial helium is separated from natural gas, where it can accumulate over time from radioactive decay.',
  'copper-name': 'The name copper traces back to Cyprus, an island historically associated with the metal.',
  'copper-bronze': 'Mixing copper with tin creates bronze, an alloy that helped give the Bronze Age its name.',
  'copper-wire': 'Copper draws into wire and carries electrical current well, making it especially useful for motors and cables.',
  'copper-ancient': 'Archaeologists have found copper beads in northern Iraq that are more than ten thousand years old.',
  'copper-blood': 'Some crustaceans transport oxygen using a copper-containing protein instead of the iron-containing haemoglobin found in mammals.',
  'tungsten-melting': 'Tungsten melts at over 3,400 °C, making it one of the most heat-resistant pure metals.',
  'tungsten-carbide': 'Combine tungsten and carbon and you can get tungsten carbide, which is hard enough for industrial cutting tools.',
  'tungsten-symbol': 'Tungsten’s chemical symbol is W, a reference to its alternative name, wolfram.',
  'tungsten-lamps': 'Old incandescent light bulbs used thin tungsten filaments because the metal could withstand extreme heat.',
  'tungsten-discovery': 'Two Spanish brothers, Juan and Fausto Elhuyar, isolated tungsten metal in 1783.',
  'cheetah-speed': 'At full sprint, a cheetah can cover about seven metres in a single stride.',
  'cheetah-spots': 'A cheetah’s spot and tail-ring patterns are individually distinctive, helping researchers recognize animals in the wild.',
  'cheetah-tail': 'A cheetah uses its long tail like a counterbalance when it turns at speed.',
  'cheetah-voice': 'Cheetahs do not roar. They communicate with sounds such as chirps, purrs and growls.',
  'cheetah-claws': 'The semi-retractable claws of a cheetah provide extra grip as it accelerates.',
  'cheetah-coalition': 'Male cheetahs sometimes live and hunt together in small groups called coalitions.',
  'elephant-trunk': 'An elephant’s trunk combines an elongated nose and upper lip. It contains thousands of muscle units but no bones.',
  'elephant-ear': 'Flapping its large, blood-vessel-rich ears helps an elephant lose heat on warm days.',
  'elephant-feet': 'Elephants walk on their toes, supported by a thick cushioning pad inside each foot.',
  'elephant-teeth': 'Asian elephants have six successive sets of molars that move forward through the jaw as the old teeth wear out.',
  'elephant-tusk': 'Elephant tusks are elongated incisor teeth that continue growing throughout the animal’s life.',
  'elephant-infrasound': 'Elephants can use deep rumbles below the range of human hearing to speak to other elephants kilometres away.',
  'elephant-sleep':
      'An elephant can rest while standing as well as while lying down.',
  'math-triangle-inequality': 'A triangle with sides of 2, 3 and 6 units cannot exist: the two shortest sides cannot reach across the longest.',
  'math-number-bases': 'The number written as 101 in binary represents five in ordinary decimal notation.',
  'math-decimal': 'One third is the repeating decimal 0.333… because division by three never finishes in base ten.',
  'math-lock': 'A four-digit PIN with repeated digits allowed and leading zeroes permitted has 10,000 possible combinations.',
  'math-powers': 'A thousand cubed is a billion, because multiplying three thousand-sized factors produces nine zeroes.',
  'math-convert':
      'A speed of 36 kilometres per hour is exactly 10 metres per second.',
  'math-coordinates': 'The distance from (0, 0) to (3, 4) on a flat coordinate grid is exactly five units.',
  'math-mean-median': 'When five measurements are arranged from smallest to largest, the third measurement is their median.',
  'math-sequence': 'In a Fibonacci sequence, each term after the first two is formed by adding the previous pair.',
  'math-clock-minutes': 'The hour hand of a clock moves half a degree every minute, while the minute hand moves six degrees.',
  'math-area-parallelogram': 'A parallelogram’s area equals its base multiplied by its perpendicular height, even if the sides are tilted.',
  'math-hex-colour': 'A six-digit RGB hex colour can represent 16,777,216 different red, green and blue combinations.',
  'math-lucky-seven': 'The chance of rolling at least one six in two independent rolls of a fair die is 11 out of 36.',
  'math-commute': 'A 20-minute walk each weekday adds up to 100 minutes of walking in five days.',
  'money-price-per-page':
      'A 200-page notebook costing ₹100 works out to 50 paise per page.',
  'money-change-count': 'With ₹50, ₹20 and ₹5 in your wallet, you can make an exact ₹75 payment using just three pieces of currency.',
  'asteroid-leftovers': 'Asteroids preserve rocky leftovers from the solar system’s early days, roughly 4.6 billion years ago.',
  'asteroid-belt': 'Most asteroids orbit between Mars and Jupiter in the main asteroid belt.',
  'asteroid-mass': 'Put every asteroid together and their total mass would still be smaller than Earth’s Moon.',
  'asteroid-shapes':
      'Many asteroids are lumpy or cratered rather than round like a planet.',
  'asteroid-moons':
      'Some asteroids have their own little moons. A few even have two.',
  'asteroid-binary':
      'A binary asteroid is a pair of rocky bodies orbiting each other.',
  'asteroid-dark':
      'C-type asteroids are dark and are among the most common asteroid types.',
  'asteroid-stony': 'S-type asteroids contain rocky silicates and nickel-iron.',
  'asteroid-trojan': 'Trojan asteroids share a planet’s orbit while gathering near stable regions ahead of or behind it.',
  'asteroid-name': 'One asteroid named Mr. Spock honours a cat, rather than a science-fiction character.',
  'heritage-sanchi-hill':
      'The Buddhist monuments at Sanchi sit on a hill about 40 km from Bhopal.',
  'heritage-sanchi-age': 'Sanchi remained an important Buddhist centre in India for many centuries, until around the 12th century.',
  'heritage-sanchi-mix': 'Sanchi includes stupas, temples, monasteries and stone pillars at one historic site.',
  'heritage-sanchi-stupa':
      'Sanchi’s Great Stupa has a dome more than 36 metres across.',
  'heritage-sanchi-ashoka': 'Emperor Ashoka helped establish Sanchi as a Buddhist sanctuary in the third century BCE.',
  'heritage-vav-century': 'Rani-ki-Vav in Gujarat was built in the 11th century as a memorial to a king.',
  'heritage-vav-water': 'A stepwell stores water underground and lets people descend by stairs to reach it.',
  'heritage-vav-levels':
      'Rani-ki-Vav has seven levels of stairs and intricate sculptural panels.',
  'heritage-vav-depth': 'At Rani-ki-Vav, the deepest stair level reaches a tank about 23 metres below the surface.',
  'heritage-vav-art': 'Rani-ki-Vav contains hundreds of large sculptures and many smaller carvings.',
  'comet-two-tails': 'A comet can grow two tails: one made mostly of dust, the other of ionised gas.',
  'comet-oort-trip': 'Some comets from the distant Oort Cloud may take millions of years to orbit the Sun once.',
  'comet-short-period': 'Astronomers call a comet short-period when it takes less than 200 years to orbit the Sun.',
  'comet-sunward': 'A sungrazing comet can pass so close to the Sun that it breaks apart or evaporates.',
  'comet-nucleus': 'The solid centre of a comet is its nucleus. Sunlight can turn its ices into a surrounding cloud called a coma.',
  'turtle-clutch': 'A sea turtle uses her rear flippers to dig a sand nest. The eggs laid together are called a clutch.',
  'turtle-temperature': 'For sea turtles, cooler nest temperatures tend to produce males and warmer ones females.',
  'turtle-day-nest': 'Kemp’s ridley sea turtles are unusual because they routinely nest in daylight.',
  'turtle-shell': 'Sea turtles cannot pull their heads and flippers inside their shells like many land turtles can.',
  'turtle-loggerhead-years': 'Loggerhead turtles may spend their first seven to fifteen years in the open ocean.',
  'turtle-leatherback-jelly': 'Backward-pointing spines in a leatherback turtle’s mouth help it hold slippery jellyfish.',
  'copper-heat': 'Copper conducts heat as well as electricity, which is why it appears in heat exchangers and wiring.',
  'heritage-vav-shaft': 'The main well shaft at Rani-ki-Vav is roughly ten metres wide and thirty metres deep.',
};

enum PipFactTopic { space, india, nature, materials, everyday }

const pipFactTopicNames = <PipFactTopic, String>{
  PipFactTopic.space: 'Space',
  PipFactTopic.india: 'India',
  PipFactTopic.nature: 'Nature',
  PipFactTopic.materials: 'Materials',
  PipFactTopic.everyday: 'Money & maths',
};

PipFactTopic topicForFact(String id) {
  final prefix = id.split('-').first;
  if (const {
    'mercury',
    'venus',
    'earth',
    'mars',
    'jupiter',
    'saturn',
    'uranus',
    'neptune',
    'moon',
    'sun',
    'comet',
    'asteroid',
    'ceres',
    'pluto',
  }.contains(prefix)) {
    return PipFactTopic.space;
  }
  if (const {'india', 'heritage'}.contains(prefix)) return PipFactTopic.india;
  if (const {
    'water',
    'coral',
    'turtle',
    'flamingo',
    'panda',
    'cheetah',
    'elephant',
  }.contains(prefix)) {
    return PipFactTopic.nature;
  }
  if (const {
    'carbon',
    'silicon',
    'helium',
    'copper',
    'tungsten',
  }.contains(prefix)) {
    return PipFactTopic.materials;
  }
  return PipFactTopic.everyday;
}

class FactDeck {
  FactDeck({Random? random}) : _random = random ?? Random();
  final Random _random;
  final _seen = <String>{};
  String? last;
  static const key = 'pip.facts.v1';

  void restore(String? source) {
    if (source == null) return;
    try {
      final ids = jsonDecode(source);
      if (ids is List) {
        _seen.addAll(ids.whereType<String>().where(pipFacts.containsKey));
        last = _seen.lastOrNull;
      }
    } on FormatException {
      _seen.clear();
    }
  }

  String draw({Set<PipFactTopic>? topics}) {
    final selected = topics ?? PipFactTopic.values.toSet();
    if (selected.isEmpty) {
      throw ArgumentError('Choose at least one fact topic.');
    }
    final pool = pipFacts.keys
        .where((id) => selected.contains(topicForFact(id)))
        .toList();
    if (pool.isEmpty) throw StateError('No facts in selected topics.');
    if (pool.every(_seen.contains)) _seen.removeAll(pool);
    var options = pool
        .where((id) => !_seen.contains(id) && id != last)
        .toList();
    if (options.isEmpty) {
      options = pool.where((id) => !_seen.contains(id)).toList();
    }
    final id = options[_random.nextInt(options.length)];
    last = id;
    _seen.add(id);
    return pipFacts[id]!;
  }

  String get snapshot => jsonEncode(_seen.toList());
  Future<void> save() => LedgerDatabase.instance.setSetting(key, snapshot);
}
