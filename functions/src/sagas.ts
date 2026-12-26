/**
 * The sagas a movie is of. TMDB's collections cover most of them (Rocky, the
 * three Spider-Man, Fast & Furious...); the ones it mixes (every X-Men in one)
 * or doesn't know (Marvel's Infinity Saga) are told here. Only those: one
 * that TMDB already keeps whole (Fast & Furious, with Hobbs & Shaw) isn't.
 *
 * Each movie goes by its TMDB id, its original title and its year: one whose
 * id brings something else is looked up by name, and left out if it isn't
 * found, so a wrong number here never shows a stranger in a saga.
 */
import { type MovieResult, toMovie } from './tmdb.js';

/** Which saga: TMDB's collection by its number, or one of ours by its key. */
export interface SagaRef {
  id: string;
  /** Whole, as it's shown: "Saga Star Wars", "Spider-Man de Tom Holland". */
  name: string;
}

type Name = { es: string; en: string; ja: string };
/** TMDB id (0: looked up), original title, year, and its phase (Marvel's). */
type Entry = readonly [id: number, title: string, year: number, phase?: number];

interface Known {
  key: string;
  name: Name;
  /**
   * `part`: one stretch of a longer saga, in place of TMDB's collection (which
   * mixes them). `within`: the same, with the whole collection after it.
   * `universe`: many sagas together, after the movie's own.
   */
  kind: 'part' | 'within' | 'universe';
  movies: readonly Entry[];
}

const xFirst: Entry[] = [
  [36657, 'X-Men', 2000],
  [36658, 'X2', 2003],
  [36668, 'X-Men: The Last Stand', 2006],
];
const xYoung: Entry[] = [
  [49538, 'X-Men: First Class', 2011],
  [127585, 'X-Men: Days of Future Past', 2014],
  [246655, 'X-Men: Apocalypse', 2016],
  [320288, 'Dark Phoenix', 2019],
];
const swOriginal: Entry[] = [
  [11, 'Star Wars', 1977],
  [1891, 'The Empire Strikes Back', 1980],
  [1892, 'Return of the Jedi', 1983],
];
const swPrequels: Entry[] = [
  [1893, 'Star Wars: Episode I - The Phantom Menace', 1999],
  [1894, 'Star Wars: Episode II - Attack of the Clones', 2002],
  [1895, 'Star Wars: Episode III - Revenge of the Sith', 2005],
];
const swSequels: Entry[] = [
  [140607, 'Star Wars: The Force Awakens', 2015],
  [181808, 'Star Wars: The Last Jedi', 2017],
  [181812, 'Star Wars: The Rise of Skywalker', 2019],
];
const manOfSteel: Entry = [49521, 'Man of Steel', 2013];
const batmanVSuperman: Entry = [209112, 'Batman v Superman: Dawn of Justice', 2016];
const justiceLeague: Entry = [141052, 'Justice League', 2017];
const snyderCut: Entry = [791373, "Zack Snyder's Justice League", 2021];

export const SAGAS: readonly Known[] = [
  // ── Marvel ──
  {
    key: 'marvel-infinito',
    name: { es: 'Saga del Infinito · Marvel', en: 'The Infinity Saga · Marvel', ja: 'インフィニティ・サーガ・マーベル' },
    kind: 'universe',
    movies: [
      [1726, 'Iron Man', 2008, 1],
      [1724, 'The Incredible Hulk', 2008, 1],
      [10138, 'Iron Man 2', 2010, 1],
      [10195, 'Thor', 2011, 1],
      [1771, 'Captain America: The First Avenger', 2011, 1],
      [24428, 'The Avengers', 2012, 1],
      [68721, 'Iron Man 3', 2013, 2],
      [76338, 'Thor: The Dark World', 2013, 2],
      [100402, 'Captain America: The Winter Soldier', 2014, 2],
      [118340, 'Guardians of the Galaxy', 2014, 2],
      [99861, 'Avengers: Age of Ultron', 2015, 2],
      [102899, 'Ant-Man', 2015, 2],
      [271110, 'Captain America: Civil War', 2016, 3],
      [284052, 'Doctor Strange', 2016, 3],
      [283995, 'Guardians of the Galaxy Vol. 2', 2017, 3],
      [315635, 'Spider-Man: Homecoming', 2017, 3],
      [284053, 'Thor: Ragnarok', 2017, 3],
      [284054, 'Black Panther', 2018, 3],
      [299536, 'Avengers: Infinity War', 2018, 3],
      [363088, 'Ant-Man and the Wasp', 2018, 3],
      [299537, 'Captain Marvel', 2019, 3],
      [299534, 'Avengers: Endgame', 2019, 3],
      [429617, 'Spider-Man: Far From Home', 2019, 3],
    ],
  },
  {
    key: 'marvel-multiverso',
    name: { es: 'Saga del Multiverso · Marvel', en: 'The Multiverse Saga · Marvel', ja: 'マルチバース・サーガ・マーベル' },
    kind: 'universe',
    movies: [
      [497698, 'Black Widow', 2021, 4],
      [566525, 'Shang-Chi and the Legend of the Ten Rings', 2021, 4],
      [524434, 'Eternals', 2021, 4],
      [634649, 'Spider-Man: No Way Home', 2021, 4],
      [453395, 'Doctor Strange in the Multiverse of Madness', 2022, 4],
      [616037, 'Thor: Love and Thunder', 2022, 4],
      [505642, 'Black Panther: Wakanda Forever', 2022, 4],
      [640146, 'Ant-Man and the Wasp: Quantumania', 2023, 5],
      [447365, 'Guardians of the Galaxy Vol. 3', 2023, 5],
      [609681, 'The Marvels', 2023, 5],
      [533535, 'Deadpool & Wolverine', 2024, 5],
      [822119, 'Captain America: Brave New World', 2025, 5],
      [986056, 'Thunderbolts*', 2025, 5],
      [617126, 'The Fantastic Four: First Steps', 2025, 6],
      [969681, 'Spider-Man: Brand New Day', 2026, 6],
      [1003596, 'Avengers: Doomsday', 2026, 6],
      [1003598, 'Avengers: Secret Wars', 2027, 6],
    ],
  },
  {
    key: 'x-men-original',
    name: { es: 'X-Men: la trilogía original', en: 'X-Men: the original trilogy', ja: 'X-MEN：オリジナル三部作' },
    kind: 'part',
    movies: xFirst,
  },
  {
    key: 'x-men-jovenes',
    name: { es: 'X-Men: primera generación', en: 'X-Men: the First Class years', ja: 'X-MEN：ファースト・ジェネレーション' },
    kind: 'part',
    movies: xYoung,
  },
  {
    key: 'x-men',
    name: { es: 'Universo X-Men', en: 'The X-Men universe', ja: 'X-MENユニバース' },
    kind: 'universe',
    movies: [
      ...xFirst,
      [2080, 'X-Men Origins: Wolverine', 2009],
      [76170, 'The Wolverine', 2013],
      [293660, 'Deadpool', 2016],
      [263115, 'Logan', 2017],
      [383498, 'Deadpool 2', 2018],
      [340102, 'The New Mutants', 2020],
      ...xYoung,
    ],
  },
  {
    key: 'spider-man-sony',
    name: { es: 'Villanos de Spider-Man · Sony', en: "Sony's Spider-Man universe", ja: 'ソニーズ・スパイダーマン・ユニバース' },
    kind: 'universe',
    movies: [
      [335983, 'Venom', 2018],
      [580489, 'Venom: Let There Be Carnage', 2021],
      [526896, 'Morbius', 2022],
      [634492, 'Madame Web', 2024],
      [912649, 'Venom: The Last Dance', 2024],
      [539972, 'Kraven the Hunter', 2024],
    ],
  },
  // ── DC ──
  {
    key: 'superman-reeve',
    name: { es: 'Superman de Christopher Reeve', en: "Christopher Reeve's Superman", ja: 'スーパーマン（クリストファー・リーヴ）' },
    kind: 'part',
    movies: [
      [1924, 'Superman', 1978],
      [8536, 'Superman II', 1980],
      [9531, 'Superman III', 1983],
      [11411, 'Superman IV: The Quest for Peace', 1987],
    ],
  },
  {
    key: 'superman-cavill',
    name: { es: 'Superman de Henry Cavill', en: "Henry Cavill's Superman", ja: 'スーパーマン（ヘンリー・カヴィル）' },
    kind: 'part',
    movies: [manOfSteel, batmanVSuperman, justiceLeague, snyderCut],
  },
  {
    key: 'batman-clasico',
    name: { es: 'Batman de los 90', en: 'Batman of the 90s', ja: 'バットマン（1989〜1997）' },
    kind: 'part',
    movies: [
      [268, 'Batman', 1989],
      [364, 'Batman Returns', 1992],
      [414, 'Batman Forever', 1995],
      [415, 'Batman & Robin', 1997],
    ],
  },
  {
    key: 'batman-bale',
    name: { es: 'Batman de Christian Bale', en: "Christian Bale's Batman", ja: 'ダークナイト三部作' },
    kind: 'part',
    movies: [
      [272, 'Batman Begins', 2005],
      [155, 'The Dark Knight', 2008],
      [49026, 'The Dark Knight Rises', 2012],
    ],
  },
  {
    key: 'dc-snyder',
    name: { es: 'Universo DC (2013 a 2023)', en: 'DC Extended Universe', ja: 'DCエクステンデッド・ユニバース' },
    kind: 'universe',
    movies: [
      manOfSteel,
      batmanVSuperman,
      [297761, 'Suicide Squad', 2016],
      [297762, 'Wonder Woman', 2017],
      justiceLeague,
      [297802, 'Aquaman', 2018],
      [287947, 'Shazam!', 2019],
      [495764, 'Birds of Prey (and the Fantabulous Emancipation of One Harley Quinn)', 2020],
      [464052, 'Wonder Woman 1984', 2020],
      snyderCut,
      [436969, 'The Suicide Squad', 2021],
      [436270, 'Black Adam', 2022],
      [594767, 'Shazam! Fury of the Gods', 2023],
      [298618, 'The Flash', 2023],
      [565770, 'Blue Beetle', 2023],
      [572802, 'Aquaman and the Lost Kingdom', 2023],
    ],
  },
  {
    key: 'dc-gunn',
    name: { es: 'Nuevo Universo DC', en: 'The new DC Universe', ja: '新DCユニバース' },
    kind: 'universe',
    movies: [
      [1061474, 'Superman', 2025],
      [1081003, 'Supergirl', 2026],
      [1400940, 'Clayface', 2026],
      [0, 'Man of Tomorrow', 2027],
    ],
  },
  {
    key: 'dc-animado',
    name: { es: 'DC animado (2013 a 2020)', en: 'DC Animated Movie Universe', ja: 'DCアニメイテッド・ムービー・ユニバース' },
    kind: 'universe',
    movies: [
      [0, 'Justice League: The Flashpoint Paradox', 2013],
      [0, 'Justice League: War', 2014],
      [0, 'Son of Batman', 2014],
      [0, 'Justice League: Throne of Atlantis', 2015],
      [0, 'Batman vs. Robin', 2015],
      [0, 'Batman: Bad Blood', 2016],
      [0, 'Justice League vs. Teen Titans', 2016],
      [0, 'Justice League Dark', 2017],
      [0, 'Teen Titans: The Judas Contract', 2017],
      [0, 'Suicide Squad: Hell to Pay', 2018],
      [0, 'The Death of Superman', 2018],
      [0, 'Reign of the Supermen', 2019],
      [0, 'Batman: Hush', 2019],
      [0, 'Wonder Woman: Bloodlines', 2019],
      [0, 'Justice League Dark: Apokolips War', 2020],
    ],
  },
  {
    key: 'dc-tomorrowverse',
    name: { es: 'DC animado: Tomorrowverse', en: 'DC Tomorrowverse', ja: 'DCトゥモローバース' },
    kind: 'universe',
    movies: [
      [0, 'Superman: Man of Tomorrow', 2020],
      [0, 'Justice Society: World War II', 2021],
      [0, 'Batman: The Long Halloween, Part One', 2021],
      [0, 'Batman: The Long Halloween, Part Two', 2021],
      [0, 'Green Lantern: Beware My Power', 2022],
      [0, 'Legion of Super-Heroes', 2023],
      [0, 'Justice League: Warworld', 2023],
      [0, 'Justice League: Crisis on Infinite Earths Part One', 2024],
      [0, 'Justice League: Crisis on Infinite Earths Part Two', 2024],
      [0, 'Justice League: Crisis on Infinite Earths Part Three', 2024],
    ],
  },
  // ── Star Wars ──
  {
    key: 'star-wars-original',
    name: { es: 'Star Wars: la trilogía original', en: 'Star Wars: the original trilogy', ja: 'スター・ウォーズ：オリジナル三部作' },
    kind: 'part',
    movies: swOriginal,
  },
  {
    key: 'star-wars-precuelas',
    name: { es: 'Star Wars: las precuelas', en: 'Star Wars: the prequels', ja: 'スター・ウォーズ：新三部作' },
    kind: 'part',
    movies: swPrequels,
  },
  {
    key: 'star-wars-secuelas',
    name: { es: 'Star Wars: las secuelas', en: 'Star Wars: the sequels', ja: 'スター・ウォーズ：続三部作' },
    kind: 'part',
    movies: swSequels,
  },
  {
    key: 'star-wars',
    name: { es: 'Todo Star Wars', en: 'All of Star Wars', ja: 'スター・ウォーズ全作品' },
    kind: 'universe',
    movies: [
      ...swOriginal,
      ...swPrequels,
      ...swSequels,
      [330459, 'Rogue One: A Star Wars Story', 2016],
      [348350, 'Solo: A Star Wars Story', 2018],
      [1228710, 'The Mandalorian and Grogu', 2026],
      [0, 'Star Wars: Starfighter', 2027],
    ],
  },
  // ── 007: whole in TMDB, and by who plays him ──
  {
    key: '007-connery',
    name: { es: '007 de Sean Connery', en: "Sean Connery's 007", ja: '007（ショーン・コネリー）' },
    kind: 'within',
    movies: [
      [646, 'Dr. No', 1962],
      [657, 'From Russia with Love', 1963],
      [658, 'Goldfinger', 1964],
      [660, 'Thunderball', 1965],
      [667, 'You Only Live Twice', 1967],
      [681, 'Diamonds Are Forever', 1971],
    ],
  },
  {
    key: '007-moore',
    name: { es: '007 de Roger Moore', en: "Roger Moore's 007", ja: '007（ロジャー・ムーア）' },
    kind: 'within',
    movies: [
      [253, 'Live and Let Die', 1973],
      [682, 'The Man with the Golden Gun', 1974],
      [691, 'The Spy Who Loved Me', 1977],
      [698, 'Moonraker', 1979],
      [699, 'For Your Eyes Only', 1981],
      [700, 'Octopussy', 1983],
      [707, 'A View to a Kill', 1985],
    ],
  },
  {
    key: '007-dalton',
    name: { es: '007 de Timothy Dalton', en: "Timothy Dalton's 007", ja: '007（ティモシー・ダルトン）' },
    kind: 'within',
    movies: [
      [708, 'The Living Daylights', 1987],
      [709, 'Licence to Kill', 1989],
    ],
  },
  {
    key: '007-brosnan',
    name: { es: '007 de Pierce Brosnan', en: "Pierce Brosnan's 007", ja: '007（ピアース・ブロスナン）' },
    kind: 'within',
    movies: [
      [710, 'GoldenEye', 1995],
      [714, 'Tomorrow Never Dies', 1997],
      [36643, 'The World Is Not Enough', 1999],
      [36669, 'Die Another Day', 2002],
    ],
  },
  {
    key: '007-craig',
    name: { es: '007 de Daniel Craig', en: "Daniel Craig's 007", ja: '007（ダニエル・クレイグ）' },
    kind: 'within',
    movies: [
      [36557, 'Casino Royale', 2006],
      [10764, 'Quantum of Solace', 2008],
      [37724, 'Skyfall', 2012],
      [206647, 'Spectre', 2015],
      [370172, 'No Time to Die', 2021],
    ],
  },
  // ── Others TMDB keeps whole, by their stretches ──
  {
    key: 'jurassic-park',
    name: { es: 'Parque Jurásico: la trilogía original', en: 'Jurassic Park: the original trilogy', ja: 'ジュラシック・パーク三部作' },
    kind: 'within',
    movies: [
      [329, 'Jurassic Park', 1993],
      [330, 'The Lost World: Jurassic Park', 1997],
      [331, 'Jurassic Park III', 2001],
    ],
  },
  {
    key: 'jurassic-world',
    name: { es: 'Jurassic World', en: 'Jurassic World', ja: 'ジュラシック・ワールド' },
    kind: 'within',
    movies: [
      [135397, 'Jurassic World', 2015],
      [351286, 'Jurassic World: Fallen Kingdom', 2018],
      [507086, 'Jurassic World Dominion', 2022],
      [1234821, 'Jurassic World Rebirth', 2025],
    ],
  },
  {
    key: 'halloween-2018',
    name: { es: 'Halloween (2018 a 2022)', en: 'Halloween (2018 to 2022)', ja: 'ハロウィン（2018〜2022）' },
    kind: 'within',
    movies: [
      [424139, 'Halloween', 2018],
      [610253, 'Halloween Kills', 2021],
      [616820, 'Halloween Ends', 2022],
    ],
  },
  // ── Sagas that share a world ──
  {
    key: 'mundo-magico',
    name: { es: 'Mundo mágico', en: 'Wizarding World', ja: '魔法ワールド' },
    kind: 'universe',
    movies: [
      [671, "Harry Potter and the Philosopher's Stone", 2001],
      [672, 'Harry Potter and the Chamber of Secrets', 2002],
      [673, 'Harry Potter and the Prisoner of Azkaban', 2004],
      [674, 'Harry Potter and the Goblet of Fire', 2005],
      [675, 'Harry Potter and the Order of the Phoenix', 2007],
      [767, 'Harry Potter and the Half-Blood Prince', 2009],
      [12444, 'Harry Potter and the Deathly Hallows: Part 1', 2010],
      [12445, 'Harry Potter and the Deathly Hallows: Part 2', 2011],
      [259316, 'Fantastic Beasts and Where to Find Them', 2016],
      [338952, 'Fantastic Beasts: The Crimes of Grindelwald', 2018],
      [338953, 'Fantastic Beasts: The Secrets of Dumbledore', 2022],
    ],
  },
  {
    key: 'tierra-media',
    name: { es: 'Tierra Media', en: 'Middle-earth', ja: '中つ国' },
    kind: 'universe',
    movies: [
      [120, 'The Lord of the Rings: The Fellowship of the Ring', 2001],
      [121, 'The Lord of the Rings: The Two Towers', 2002],
      [122, 'The Lord of the Rings: The Return of the King', 2003],
      [49051, 'The Hobbit: An Unexpected Journey', 2012],
      [57158, 'The Hobbit: The Desolation of Smaug', 2013],
      [122917, 'The Hobbit: The Battle of the Five Armies', 2014],
      [839033, 'The Lord of the Rings: The War of the Rohirrim', 2024],
    ],
  },
  {
    key: 'monsterverse',
    name: { es: 'Universo de Godzilla y Kong', en: 'MonsterVerse', ja: 'モンスター・ヴァース' },
    kind: 'universe',
    movies: [
      [124905, 'Godzilla', 2014],
      [293167, 'Kong: Skull Island', 2017],
      [373571, 'Godzilla: King of the Monsters', 2019],
      [399566, 'Godzilla vs. Kong', 2021],
      [823464, 'Godzilla x Kong: The New Empire', 2024],
      [0, 'Godzilla x Kong: Supernova', 2027],
    ],
  },
  {
    key: 'el-conjuro',
    name: { es: 'Universo de El conjuro', en: 'The Conjuring Universe', ja: '死霊館ユニバース' },
    kind: 'universe',
    movies: [
      [138843, 'The Conjuring', 2013],
      [250546, 'Annabelle', 2014],
      [259693, 'The Conjuring 2', 2016],
      [396422, 'Annabelle: Creation', 2017],
      [439079, 'The Nun', 2018],
      [521029, 'Annabelle Comes Home', 2019],
      [423108, 'The Conjuring: The Devil Made Me Do It', 2021],
      [968051, 'The Nun II', 2023],
      [1038392, 'The Conjuring: Last Rites', 2025],
    ],
  },
  {
    key: 'alien-depredador',
    name: { es: 'Alien y Depredador', en: 'Alien and Predator', ja: 'エイリアンとプレデター' },
    kind: 'universe',
    movies: [
      [348, 'Alien', 1979],
      [679, 'Aliens', 1986],
      [106, 'Predator', 1987],
      [169, 'Predator 2', 1990],
      [8077, 'Alien³', 1992],
      [8078, 'Alien Resurrection', 1997],
      [395, 'AVP: Alien vs. Predator', 2004],
      [440, 'Aliens vs Predator: Requiem', 2007],
      [34851, 'Predators', 2010],
      [70981, 'Prometheus', 2012],
      [126889, 'Alien: Covenant', 2017],
      [346910, 'The Predator', 2018],
      [766507, 'Prey', 2022],
      [945961, 'Alien: Romulus', 2024],
      [1242898, 'Predator: Badlands', 2025],
    ],
  },
  {
    key: 'planeta-simios',
    name: { es: 'Todo El planeta de los simios', en: 'All of Planet of the Apes', ja: '猿の惑星 全作品' },
    kind: 'universe',
    movies: [
      [871, 'Planet of the Apes', 1968],
      [1685, 'Beneath the Planet of the Apes', 1970],
      [1687, 'Escape from the Planet of the Apes', 1971],
      [1688, 'Conquest of the Planet of the Apes', 1972],
      [1705, 'Battle for the Planet of the Apes', 1973],
      [869, 'Planet of the Apes', 2001],
      [61791, 'Rise of the Planet of the Apes', 2011],
      [119450, 'Dawn of the Planet of the Apes', 2014],
      [281338, 'War for the Planet of the Apes', 2017],
      [653346, 'Kingdom of the Planet of the Apes', 2024],
    ],
  },
  {
    key: 'rocky-creed',
    name: { es: 'Rocky y Creed', en: 'Rocky and Creed', ja: 'ロッキーとクリード' },
    kind: 'universe',
    movies: [
      [1366, 'Rocky', 1976],
      [1367, 'Rocky II', 1979],
      [1371, 'Rocky III', 1982],
      [1374, 'Rocky IV', 1985],
      [1375, 'Rocky V', 1990],
      [1246, 'Rocky Balboa', 2006],
      [312221, 'Creed', 2015],
      [480530, 'Creed II', 2018],
      [677179, 'Creed III', 2023],
    ],
  },
  {
    key: 'john-wick',
    name: { es: 'Mundo de John Wick', en: 'The world of John Wick', ja: 'ジョン・ウィックの世界' },
    kind: 'universe',
    movies: [
      [245891, 'John Wick', 2014],
      [324552, 'John Wick: Chapter 2', 2017],
      [458156, 'John Wick: Chapter 3 - Parabellum', 2019],
      [603692, 'John Wick: Chapter 4', 2023],
      [541671, 'Ballerina', 2025],
    ],
  },
  {
    key: 'transformers',
    name: { es: 'Todo Transformers', en: 'All of Transformers', ja: 'トランスフォーマー全作品' },
    kind: 'universe',
    movies: [
      [1858, 'Transformers', 2007],
      [8373, 'Transformers: Revenge of the Fallen', 2009],
      [38356, 'Transformers: Dark of the Moon', 2011],
      [91314, 'Transformers: Age of Extinction', 2014],
      [335988, 'Transformers: The Last Knight', 2017],
      [424783, 'Bumblebee', 2018],
      [667538, 'Transformers: Rise of the Beasts', 2023],
      [698687, 'Transformers One', 2024],
    ],
  },
  {
    key: 'minions',
    name: { es: 'Gru y los Minions', en: 'Gru and the Minions', ja: '怪盗グルーとミニオンズ' },
    kind: 'universe',
    movies: [
      [20352, 'Despicable Me', 2010],
      [93456, 'Despicable Me 2', 2013],
      [211672, 'Minions', 2015],
      [324852, 'Despicable Me 3', 2017],
      [438148, 'Minions: The Rise of Gru', 2022],
      [519182, 'Despicable Me 4', 2024],
      [0, 'Minions 3', 2026],
    ],
  },
  {
    key: 'toy-story',
    name: { es: 'Toy Story y Lightyear', en: 'Toy Story and Lightyear', ja: 'トイ・ストーリーとバズ・ライトイヤー' },
    kind: 'universe',
    movies: [
      [862, 'Toy Story', 1995],
      [863, 'Toy Story 2', 1999],
      [10193, 'Toy Story 3', 2010],
      [301528, 'Toy Story 4', 2019],
      [718789, 'Lightyear', 2022],
      [0, 'Toy Story 5', 2026],
    ],
  },
  {
    key: 'shrek',
    name: { es: 'Shrek y el Gato con Botas', en: 'Shrek and Puss in Boots', ja: 'シュレックと長ぐつをはいたネコ' },
    kind: 'universe',
    movies: [
      [808, 'Shrek', 2001],
      [809, 'Shrek 2', 2004],
      [810, 'Shrek the Third', 2007],
      [10192, 'Shrek Forever After', 2010],
      [417859, 'Puss in Boots', 2011],
      [315162, 'Puss in Boots: The Last Wish', 2022],
    ],
  },
  {
    key: 'oceans',
    name: { es: 'La gran estafa', en: "All of Ocean's", ja: 'オーシャンズ全作品' },
    kind: 'universe',
    movies: [
      [161, "Ocean's Eleven", 2001],
      [163, "Ocean's Twelve", 2004],
      [298, "Ocean's Thirteen", 2007],
      [402900, "Ocean's Eight", 2018],
    ],
  },
];

/** TMDB's collections that only their actor tells apart. */
const COLLECTION_NAMES: Record<number, Name> = {
  556: { es: 'Spider-Man de Tobey Maguire', en: "Tobey Maguire's Spider-Man", ja: 'スパイダーマン（トビー・マグワイア）' },
  125574: { es: 'Spider-Man de Andrew Garfield', en: "Andrew Garfield's Spider-Man", ja: 'スパイダーマン（アンドリュー・ガーフィールド）' },
  531241: { es: 'Spider-Man de Tom Holland', en: "Tom Holland's Spider-Man", ja: 'スパイダーマン（トム・ホランド）' },
  1540907: { es: 'Superman de David Corenswet', en: "David Corenswet's Superman", ja: 'スーパーマン（デヴィッド・コレンスウェット）' },
};

const inLanguage = (name: Name, language: string): string =>
  language.startsWith('en') ? name.en : language.startsWith('ja') ? name.ja : name.es;

const plain = (s: string): string =>
  s
    .toLowerCase()
    .replace(/³/g, '3')
    .normalize('NFD')
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();

/** The title in its own language, whichever way TMDB sent it. */
const originalOf = (raw: Record<string, unknown>): string =>
  typeof raw.original_title === 'string' ? raw.original_title : typeof raw.title === 'string' ? raw.title : '';

const yearOf = (raw: Record<string, unknown>): number | null => {
  const m = typeof raw.release_date === 'string' ? /^(\d{4})/.exec(raw.release_date) : null;
  return m ? Number(m[1]) : null;
};

/** Whether what TMDB sent for an entry's id is that movie: its name (or a
 * longer or shorter way of it), out within a year of ours if it has a day. */
function isEntry(raw: Record<string, unknown>, [, title, year]: Entry): boolean {
  const theirs = ` ${plain(originalOf(raw))} `;
  const ours = ` ${plain(title)} `;
  const when = yearOf(raw);
  return theirs.trim() !== '' && (theirs.includes(ours) || ours.includes(theirs)) && (when === null || Math.abs(when - year) <= 1);
}

/** The movie by its name: the most voted with that very name, of that year. */
export function pickByName(rows: unknown, entry: Entry): Record<string, unknown> | null {
  if (!Array.isArray(rows)) return null;
  const same = (rows as Record<string, unknown>[]).filter(
    (r) => plain(originalOf(r)) === plain(entry[1]) && Math.abs((yearOf(r) ?? -9) - entry[2]) <= 1,
  );
  const votes = (r: Record<string, unknown>) => (typeof r.vote_count === 'number' ? r.vote_count : 0);
  return same.sort((a, b) => votes(b) - votes(a))[0] ?? null;
}

/** "Star Wars - Colección", "Star Wars Collection" → "Star Wars". A name that
 * is only that word stays. */
export function sagaName(name: string): string {
  const bare = name
    .replace(/[\s\-–—:・]*[([（［]?\s*(?:colecci[oó]n|collection|saga|シリーズ|コレクション)\s*[)\]）］]?\s*$/iu, '')
    .replace(/^(?:la\s+)?(?:colecci[oó]n|saga)(?:\s*[-–—:]\s*|\s+(?!del?\s))/iu, '')
    .trim();
  return bare && !/^(?:the|el|la|los|las)$/i.test(bare) ? bare : name;
}

function collectionName(id: number, raw: string, language: string): string {
  const known = COLLECTION_NAMES[id];
  if (known) return inLanguage(known, language);
  const bare = sagaName(raw);
  if (language.startsWith('en')) return `${bare} saga`;
  if (language.startsWith('ja')) return `${bare}シリーズ`;
  return /^(?:la\s+)?(?:saga|trilog[ií]a)\b/i.test(bare) ? bare : `Saga ${bare}`;
}

/** The sagas of a movie (TMDB's details of it), the closest first: its own,
 * then the universe it belongs to. */
export function sagasOf(raw: Record<string, unknown>, language: string): SagaRef[] {
  const mine = SAGAS.filter((s) =>
    s.movies.some((e) =>
      raw.id === e[0]
        ? isEntry(raw, e)
        : // Ours has another number for it: the same movie by its name.
          plain(originalOf(raw)) === plain(e[1]) && yearOf(raw) === e[2] && Number(raw.vote_count ?? 0) >= 200,
    ),
  );
  const ref = (s: Known): SagaRef => ({ id: s.key, name: inLanguage(s.name, language) });
  const out = mine.filter((s) => s.kind !== 'universe').map(ref);
  const c = (raw.belongs_to_collection ?? {}) as Record<string, unknown>;
  if (typeof c.id === 'number' && typeof c.name === 'string' && c.name.trim() && !mine.some((s) => s.kind === 'part')) {
    out.push({ id: String(c.id), name: collectionName(c.id, c.name.trim(), language) });
  }
  return [...out, ...mine.filter((s) => s.kind === 'universe').map(ref)];
}

/** One of a saga's movies: with its phase, when the saga goes by them. */
export type SagaMovie = MovieResult & { phase?: number };

const byRelease = (a: MovieResult, b: MovieResult) =>
  (a.releaseDate ?? '9999').localeCompare(b.releaseDate ?? '9999') || a.id - b.id;

/** A collection's movies in the order they came out: the ones without a day
 * yet last, and nothing that is still only a name. */
export function toSagaMovies(raw: Record<string, unknown>): SagaMovie[] {
  const parts = Array.isArray(raw.parts) ? (raw.parts as Record<string, unknown>[]) : [];
  return parts
    .map((p) => toMovie(p, 'movie'))
    .filter((m): m is MovieResult => m !== null && (m.poster !== null || m.releaseDate !== null))
    .sort(byRelease);
}

/** Whether [id] can be asked: a collection's number or one of ours. */
export const isSaga = (id: string): boolean => /^[1-9]\d{0,8}$/.test(id) || SAGAS.some((s) => s.key === id);

/** How many of a saga's movies are asked to TMDB at once. */
const AT_ONCE = 8;

/**
 * A saga's movies as they came out. `whole` is false when TMDB failed for
 * some of ours: shown without them, and asked again soon.
 */
export async function sagaMovies(
  id: string,
  get: (path: string, params: Record<string, string>) => Promise<Record<string, unknown>>,
): Promise<{ results: SagaMovie[]; whole: boolean }> {
  const ours = SAGAS.find((s) => s.key === id);
  if (!ours) return { results: toSagaMovies(await get(`/collection/${id}`, {})), whole: true };
  const found: SagaMovie[] = [];
  let failed = 0;
  let last: unknown;
  for (let i = 0; i < ours.movies.length; i += AT_ONCE) {
    await Promise.all(
      ours.movies.slice(i, i + AT_ONCE).map(async (e) => {
        try {
          const byId = e[0] > 0 ? await get(`/movie/${e[0]}`, {}) : {};
          const raw = isEntry(byId, e)
            ? byId
            : pickByName((await get('/search/movie', { query: e[1], primary_release_year: String(e[2]), include_adult: 'false' })).results, e);
          const movie = raw && toMovie(raw, 'movie');
          if (movie) found.push(e[3] === undefined ? movie : { ...movie, phase: e[3] });
        } catch (err) {
          failed++;
          last = err;
        }
      }),
    );
  }
  if (found.length === 0 && failed > 0) throw last;
  // A re-release can bring one twice.
  const once = [...new Map(found.map((m) => [m.id, m])).values()];
  return { results: once.sort(byRelease), whole: failed === 0 };
}
