// Structured briefing content for all 3 stages.
// Body text uses **bold** markers for key facts the player must memorise.
// Key terms appear as chips at the bottom of each card.
// Content is ordered to match the topic_tags in each stage's question seed.

class BriefingTopic {
  final String topicTag;
  final String title;
  final String body;
  final List<String> keyTerms;
  const BriefingTopic({
    required this.topicTag,
    required this.title,
    required this.body,
    required this.keyTerms,
  });
}

// ── Stage 1: Greece ──────────────────────────────────────────────────

const List<BriefingTopic> _greeceTopics = [
  BriefingTopic(
    topicTag: 'mythology',
    title: 'Ancient Greek Mythology',
    body:
        'Twelve major gods lived on **Mount Olympus**. '
        '**Zeus**, the king of the gods, ruled the sky and hurled **thunderbolts**; '
        'his brothers **Poseidon** (god of the seas) and **Hades** (ruler of the underworld) '
        'each governed their own realm. Apollo was the god of the sun, Ares of war, '
        'and Athena of wisdom.\n\n'
        'The hero **Theseus**, prince of Athens, entered the **labyrinth of Crete** — '
        'built by the craftsman **Daedalus** — and slew the **Minotaur**, '
        'using a ball of thread given by the princess **Ariadne** to find his way back out. '
        'He was ending the tribute of young Athenians sent to King Minos of Crete.\n\n'
        'The winged horse **Pegasus** was born from the blood of the Gorgon **Medusa** '
        'when the hero **Perseus** slew her. The hero **Bellerophon** later rode Pegasus '
        'to slay the fire-breathing Chimera. Zeus eventually placed Pegasus among '
        'the stars as a constellation.',
    keyTerms: [
      'Zeus', 'Olympus', 'Poseidon', 'Hades',
      'Theseus', 'Minotaur', 'Ariadne', 'Pegasus', 'Perseus', 'Medusa',
    ],
  ),
  BriefingTopic(
    topicTag: 'ancient_history',
    title: 'Ancient Greece & Democracy',
    body:
        'One city-state became legendary for its military discipline. '
        'Boys there entered the **agoge** military training programme at **age 7**. '
        'In **480 BC**, **300 warriors** from this city-state made a famous last stand '
        'at the mountain pass of **Thermopylae** against the Persian army of Xerxes, '
        'buying time for the rest of Greece.\n\n'
        'Ten years earlier, in **490 BC**, the Athenian army decisively defeated '
        'the Persian forces of **Darius I** at the **Battle of Marathon**. '
        'According to legend, the messenger **Pheidippides** ran ~40 km to Athens '
        'to announce the victory — inspiring the modern **marathon race**.\n\n'
        '**Aristotle** tutored the young **Alexander the Great** from age 13, '
        'at the request of his father **Philip II of Macedon**. '
        'Aristotle later founded the **Lyceum** school in Athens.\n\n'
        'Athens also invented democracy. The **Ekklesia** was the sovereign '
        'democratic assembly, open to all **male citizens over 18**. It met on the '
        '**Pnyx hill** and voted on legislation, war, and foreign policy. '
        'A smaller council, the **Boule**, prepared agenda items.\n\n'
        'The **ancient Olympic Games** were held at **Olympia** in the Peloponnese '
        'from **776 BC**, as a religious and athletic festival honouring **Zeus**. '
        'A sacred truce called **ekecheiria** halted all wars during the Games.',
    keyTerms: [
      'agoge', 'Thermopylae 480 BC', 'Marathon 490 BC', 'Darius I',
      'Pheidippides', 'Aristotle', 'Alexander', 'Philip II', 'Lyceum',
      'Ekklesia', 'Pnyx', 'Olympics 776 BC', 'Zeus',
    ],
  ),
  BriefingTopic(
    topicTag: 'byzantine',
    title: 'The Byzantine Empire',
    body:
        'After the fall of Rome in the West, the **Byzantine Empire** — the eastern '
        'Roman Empire — continued for over 1,000 years from its capital **Constantinople** '
        '(modern Istanbul). Its emperors called themselves Roman and spoke Greek.\n\n'
        'The empire finally ended on **29 May 1453**, when Ottoman Sultan '
        '**Mehmed II** conquered Constantinople after a 53-day siege. '
        'The last emperor, **Constantine XI Palaiologos**, died fighting on the city walls '
        'rather than flee — sharing his name with **Constantine the Great**, '
        'the founder of the capital. '
        'The fall of Constantinople ended the Byzantine Empire after **1,100 years**.',
    keyTerms: [
      'Constantinople', 'Byzantine', 'Mehmed II', '29 May 1453',
      'Constantine XI Palaiologos', '1,100 years',
    ],
  ),
  BriefingTopic(
    topicTag: 'modern_history',
    title: 'Modern Greece',
    body:
        'The **Greek War of Independence** began on **25 March 1821**, '
        'when Greeks rose up against four centuries of Ottoman rule. '
        'The date is now celebrated as Greece\'s national day.\n\n'
        'Formal international recognition came with the **London Protocol of '
        '3 February 1830**, signed by **Britain, France, and Russia**. '
        'Note: the war started in **1821**, but recognition came in **1830**.\n\n'
        'In the modern era, Greece joined the **European Economic Community (EEC)** '
        'on **1 January 1981**, becoming its **10th member state**. '
        'The accession treaty had been signed in 1979.',
    keyTerms: [
      '25 March 1821', 'London Protocol', '3 February 1830',
      'Britain France Russia', 'EEC 1981', '10th member',
    ],
  ),
  BriefingTopic(
    topicTag: 'culture',
    title: 'Greek Culture & Literature',
    body:
        '**Homer** is the legendary ancient Greek poet attributed with two epic poems: '
        'the **Iliad** (about the Trojan War and the hero Achilles) and the '
        '**Odyssey** (the ten-year voyage home of **Odysseus** after the war). '
        'Homer is often called the father of **Western literature**, though scholars '
        'debate whether he was one person or a tradition of oral poets.\n\n'
        'The dance **Sirtaki** was composed by **Mikis Theodorakis** specifically for '
        'the **1964 film "Zorba the Greek"**, starring **Anthony Quinn**. '
        'It blends the slow and fast rhythms of the **Hasapiko** and **Hasaposerviko** '
        'traditional dances, and became an international symbol of Greek culture.',
    keyTerms: [
      'Homer', 'Iliad', 'Odyssey', 'Odysseus',
      'Sirtaki', 'Theodorakis', '1964', 'Zorba the Greek',
    ],
  ),
  BriefingTopic(
    topicTag: 'geography',
    title: 'Greek Geography',
    body:
        'Greece consists of a mainland peninsula and roughly 6,000 islands. '
        'The **largest island** is **Crete**, covering **8,336 km²**. '
        'Crete is home to the ancient **Palace of Knossos**, the centre of the '
        '**Minoan civilisation** (c. **2700–1450 BC**) — Europe\'s first advanced society. '
        'In mythology, Crete was also the birthplace of **Zeus** himself. '
        'Other well-known islands include Rhodes, Corfu, Lesbos, and Mykonos.',
    keyTerms: [
      'Crete', '8,336 km²', 'Knossos', 'Minoan', '2700–1450 BC', 'largest island',
    ],
  ),
  BriefingTopic(
    topicTag: 'philosophy',
    title: 'Greek Philosophy',
    body:
        'Ancient Athens produced history\'s greatest philosophers. '
        '**Socrates** (c. 470–399 BC) questioned citizens in the agora (marketplace), '
        'developing the "Socratic method" of questioning. He is associated with '
        'the saying: **"I know that I know nothing."**\n\n'
        'In **399 BC**, Socrates was put on trial for **impiety** and **corrupting '
        'the youth** of Athens. Found guilty, he refused to flee or recant, '
        'and drank **hemlock** poison to carry out his death sentence. '
        'His ideas were recorded by his student **Plato** in works called the **Dialogues**.\n\n'
        'Plato in turn taught **Aristotle**, who tutored Alexander the Great — '
        'creating the famous philosophical chain: **Socrates → Plato → Aristotle → Alexander**.',
    keyTerms: [
      'Socrates', 'hemlock', '399 BC', 'impiety', 'Plato', 'Dialogues', 'Aristotle',
    ],
  ),
];

// ── Stage 2: United Kingdom ──────────────────────────────────────────

const List<BriefingTopic> _ukTopics = [
  BriefingTopic(
    topicTag: 'monarchy',
    title: 'The British Monarchy',
    body:
        'The **Tudor dynasty** was founded by **Henry VII**, who defeated '
        '**Richard III** at the **Battle of Bosworth Field** in **1485**, '
        'ending the Wars of the Roses. His son **Henry VIII** (the second Tudor) '
        'is famous for having **six wives**: Catherine of Aragon, Anne Boleyn, '
        'Jane Seymour, Anne of Cleves, Catherine Howard, and Catherine Parr. '
        'The mnemonic: **"Divorced, beheaded, died; divorced, beheaded, survived."** '
        'His desire for a male heir and a divorce drove the English Reformation.\n\n'
        'In **December 1936**, **Edward VIII** abdicated the throne to marry '
        'the American divorcée **Wallis Simpson** — the only British monarch '
        'to voluntarily give up the Crown. His brother became **George VI**, '
        'who led Britain through World War II and whose **stammer** was depicted '
        'in the film *The King\'s Speech*. George VI was the father of '
        '**Queen Elizabeth II**, who reigned from **1952 to 2022**.',
    keyTerms: [
      'Henry VII', 'Bosworth 1485', 'Tudor', 'Henry VIII', '6 wives',
      'Edward VIII abdication', 'George VI', 'Elizabeth II',
    ],
  ),
  BriefingTopic(
    topicTag: 'medieval',
    title: 'Medieval England',
    body:
        '**Magna Carta** ("Great Charter") was sealed by King **John** on '
        '**15 June 1215** at **Runnymede** beside the River Thames. '
        'It established for the first time that **the king was subject to the rule of law**, '
        'not above it. Magna Carta is a cornerstone of constitutional government worldwide.\n\n'
        'The **Battle of Hastings** on **14 October 1066** saw '
        '**Harold Godwinson** — the last Anglo-Saxon king of England — '
        'defeated and killed by the Norman forces of **William the Conqueror**. '
        'Legend says Harold was struck by an **arrow in the eye**. '
        'The Norman invasion transformed the English language, culture, and legal system, '
        'introducing French vocabulary and feudal governance.',
    keyTerms: [
      'Magna Carta', 'King John', '1215', 'Runnymede',
      'Harold Godwinson', 'Hastings 1066', 'William the Conqueror', 'Anglo-Saxon',
    ],
  ),
  BriefingTopic(
    topicTag: 'culture',
    title: 'British Culture & Identity',
    body:
        'The **Football Association (FA)** was founded in London on '
        '**26 October 1863**, drawing up the first standardised rules '
        'for what we now call **Association Football (soccer)**, '
        'separating it from the **handling game** (rugby). '
        'Today association football is the world\'s most popular sport.\n\n'
        'England\'s **national flower** is the **Tudor Rose** — a symbol created by '
        '**Henry VII** who united the **red rose of Lancaster** with the '
        '**white rose of York** after the Wars of the Roses (**1455–1485**). '
        'Remember: **England = Tudor Rose**, **Scotland = Thistle**, '
        '**Wales = Daffodil**, **Ireland = Shamrock**.',
    keyTerms: [
      'FA 1863', 'Association Football', 'Tudor Rose', 'Lancaster red', 'York white',
      'Scotland=Thistle', 'Wales=Daffodil', 'Ireland=Shamrock',
    ],
  ),
  BriefingTopic(
    topicTag: 'empire',
    title: 'The British Empire',
    body:
        'At its peak, the British Empire covered roughly a quarter of the world\'s '
        'land surface. Its most significant colony was **India**, often called the '
        '"Jewel in the Crown." The campaign for Indian independence was led largely '
        'through **Mahatma Gandhi\'s** non-violent civil disobedience movement.\n\n'
        'India gained independence on **15 August 1947** under the '
        '**Indian Independence Act**. The act simultaneously created the separate '
        'nation of **Pakistan** — a process known as **Partition**, which caused '
        'massive displacement and violence. **Jawaharlal Nehru** became India\'s '
        'first Prime Minister.',
    keyTerms: [
      'India independence', '15 August 1947', 'Partition', 'Pakistan', 'Gandhi', 'Nehru',
    ],
  ),
  BriefingTopic(
    topicTag: 'modern_history',
    title: 'Modern British History',
    body:
        '**Winston Churchill** became Prime Minister in **May 1940**, '
        'replacing Neville Chamberlain after the fall of France. '
        'He led Britain through its darkest hours with famous speeches including '
        '"We shall fight on the beaches" and "Their finest hour." '
        'Churchill remained PM until **1945**, when he lost the election to '
        '**Clement Attlee** of the Labour Party.\n\n'
        'Attlee\'s government founded the **National Health Service (NHS)** on '
        '**5 July 1948**, the world\'s first universal healthcare system, '
        'free at the point of use. It was created by Health Secretary **Aneurin Bevan** '
        'and remains one of the most significant social reforms in British history.',
    keyTerms: [
      'Churchill', 'PM May 1940', 'NHS', '5 July 1948', 'Bevan', 'Attlee', '1940s',
    ],
  ),
  BriefingTopic(
    topicTag: 'literature',
    title: 'British Literature',
    body:
        '**William Shakespeare** was born in **Stratford-upon-Avon** in **1564**. '
        'He wrote **37 plays** and **154 sonnets**, including *Romeo and Juliet* '
        'and *Hamlet*, and was a part-owner of the **Globe Theatre** in London. '
        'He is widely considered the greatest writer in the English language.\n\n'
        '**Sir Arthur Conan Doyle** introduced the fictional detective '
        '**Sherlock Holmes** in the novel *A Study in Scarlet* (**1887**). '
        'Holmes famously lives at **221B Baker Street**, London — '
        'now a museum. Holmes is the most portrayed fictional human character in history.',
    keyTerms: [
      'Shakespeare', 'Stratford 1564', '37 plays', 'Globe Theatre',
      'Conan Doyle', 'Sherlock Holmes', '221B Baker Street', '1887',
    ],
  ),
  BriefingTopic(
    topicTag: 'history',
    title: 'Constitutional & Political History',
    body:
        'The **Glorious Revolution of 1688** saw the Dutch Protestant prince '
        '**William of Orange** invited by Parliament to replace the Catholic king '
        '**James II**, who fled to France. It is called "Glorious" because it was '
        'largely **bloodless**. The **Bill of Rights (1689)** that followed '
        'enshrined **parliamentary sovereignty** and individual liberties — '
        'the foundation of Britain\'s constitutional monarchy.\n\n'
        'The **Great Fire of London** burned from **2–6 September 1666**, '
        'starting in a bakery on **Pudding Lane**. It destroyed **13,200 houses**, '
        '**87 parish churches**, and the old St Paul\'s Cathedral. '
        'Architect **Sir Christopher Wren** designed much of the rebuilt city, '
        'including the new **St Paul\'s**.',
    keyTerms: [
      'Glorious Revolution 1688', 'William of Orange', 'James II', 'Bill of Rights 1689',
      'Great Fire 1666', 'Pudding Lane', 'Wren', 'St Paul\'s',
    ],
  ),
  BriefingTopic(
    topicTag: 'geography',
    title: 'British Geography',
    body:
        'The United Kingdom consists of **England**, **Scotland**, **Wales**, '
        'and **Northern Ireland**. The capital of **Scotland** is **Edinburgh** '
        '— not Glasgow (Scotland\'s largest city by population, but NOT the capital). '
        'Edinburgh is home to the **Scottish Parliament** (Holyrood) and '
        '**Edinburgh Castle**, which sits on top of an **extinct volcanic rock**. '
        'Every August, Edinburgh hosts the **world\'s largest arts festival**.',
    keyTerms: [
      'Edinburgh = Scotland\'s capital', 'Glasgow = largest (not capital)',
      'Holyrood', 'volcanic rock', 'August festival',
    ],
  ),
];

// ── Stage 3: France ──────────────────────────────────────────────────

const List<BriefingTopic> _franceTopics = [
  BriefingTopic(
    topicTag: 'revolution',
    title: 'The French Revolution',
    body:
        'The French Revolution began in **1789**. On **14 July 1789**, '
        'Parisian crowds stormed the **Bastille fortress** — a royal prison '
        'and symbol of tyranny. This date is now celebrated as **Bastille Day** '
        '(Fête Nationale), France\'s national holiday.\n\n'
        'The causes included royal bankruptcy, widespread hunger, extreme inequality '
        'between the privileged classes and the poor, and **Enlightenment ideas** '
        'about liberty and rights.\n\n'
        '**Marie Antoinette** — wife of King Louis XVI and daughter of Austrian '
        'Empress **Maria Theresa** — became a symbol of royal excess. '
        'She was guillotined on **16 October 1793** during the brutal '
        '**Reign of Terror** phase of the Revolution.\n\n'
        'From the Revolution emerged France\'s national motto: '
        '**"Liberté, Égalité, Fraternité"** (Liberty, Equality, Fraternity). '
        'It was enshrined as France\'s official motto in the **1958 Constitution** '
        'and is inscribed on public buildings across France.',
    keyTerms: [
      'Bastille 14 July 1789', 'Marie Antoinette', '16 October 1793',
      'Reign of Terror', 'Liberté Égalité Fraternité', '1958 Constitution',
    ],
  ),
  BriefingTopic(
    topicTag: 'napoleon',
    title: 'Napoleon Bonaparte',
    body:
        '**Napoleon Bonaparte** was born on **15 August 1769** in **Ajaccio**, '
        'on the island of **Corsica** — just one year after France acquired '
        'Corsica from the **Republic of Genoa**. His slight French accent '
        'reflected his Corsican origins.\n\n'
        'He rose through the military ranks during the Revolution and crowned '
        'himself Emperor in 1804. His greatest victory was at **Austerlitz (1805)**. '
        'His greatest defeat came at the **Battle of Waterloo** on '
        '**18 June 1815**, in present-day Belgium, where he was defeated by '
        'the Duke of **Wellington\'s** coalition forces.\n\n'
        'Napoleon\'s exile path: first exiled to the island of **Elba** '
        '(from which he escaped in 1815), then — after Waterloo — '
        'exiled to the remote island of **Saint Helena** in the South Atlantic, '
        'where he died in **1821**. '
        'Remember: **Corsica = birthplace**, **Elba = first exile**, '
        '**Saint Helena = final exile**.',
    keyTerms: [
      'Corsica born 1769', 'Ajaccio', 'Waterloo 18 June 1815', 'Wellington',
      'Elba (first exile)', 'Saint Helena (final exile)', 'died 1821',
    ],
  ),
  BriefingTopic(
    topicTag: 'culture',
    title: 'French Culture',
    body:
        'The **Eiffel Tower** was built in **1889** for the **Exposition Universelle '
        '(World\'s Fair)**, marking the centennial of the French Revolution. '
        'It was designed by engineer **Gustave Eiffel** and was originally '
        'intended as a **temporary** structure, to be demolished after 20 years — '
        'but it was kept because it served as a radio antenna.\n\n'
        '**Bastille Day** (Fête Nationale) is celebrated on **14 July** every year, '
        'with a military parade on the **Champs-Élysées** and fireworks at the Eiffel Tower.\n\n'
        'The **Tour de France** is the world\'s most prestigious cycling race, '
        'held annually since **1903** (except during the World Wars). '
        'It covers roughly **3,500 km** over **three weeks** and ends on '
        'the **Champs-Élysées** in Paris. Race leaders wear the iconic '
        '**yellow jersey** (maillot jaune).',
    keyTerms: [
      'Eiffel Tower 1889', 'Gustave Eiffel', 'temporary structure',
      'Bastille Day 14 July', 'Tour de France 1903', 'yellow jersey',
    ],
  ),
  BriefingTopic(
    topicTag: 'monarchy',
    title: 'French Monarchy',
    body:
        '**Louis XIV** ruled France from **1643 to 1715** — a **72-year reign**, '
        'the longest of any major European monarch. He moved the entire royal court '
        'from Paris to the magnificent **Palace of Versailles**, which he '
        'transformed from a hunting lodge into the grandest palace in Europe, '
        'housing up to 20,000 courtiers and servants.\n\n'
        'Louis XIV embodied absolute monarchy. He famously declared '
        '**"L\'état, c\'est moi"** ("I am the State"). '
        'He is known as the **"Sun King"** — because he adopted the sun as his '
        'personal symbol, suggesting that everything revolved around him.\n\n'
        'His successors **Louis XV** and **Louis XVI** (who was executed during '
        'the Revolution in 1793) continued the Versailles court.',
    keyTerms: [
      'Louis XIV', '1643–1715', '72 years', 'Versailles',
      'L\'état c\'est moi', 'Sun King', 'absolute monarchy',
    ],
  ),
  BriefingTopic(
    topicTag: 'art',
    title: 'Art in France',
    body:
        'The **Louvre** in Paris is the world\'s most visited art museum, '
        'housing some 380,000 objects. Its most famous piece is the '
        '**Mona Lisa**, painted by Italian Renaissance genius '
        '**Leonardo da Vinci** between approximately **1503 and 1519**.\n\n'
        'The painting was acquired by **King Francis I** of France — '
        'one of Leonardo\'s patrons — and has been in France ever since. '
        'It has been on display in the **Louvre** since the French Revolution. '
        'It is the **world\'s most visited and most recognised painting**.\n\n'
        'Other great artists whose works are in the Louvre include '
        'Vermeer, Rembrandt, and Delacroix.',
    keyTerms: [
      'Mona Lisa', 'Leonardo da Vinci', '1503–1519', 'King Francis I', 'Louvre',
    ],
  ),
  BriefingTopic(
    topicTag: 'modern_history',
    title: 'Modern France',
    body:
        'France entered **World War I** when it declared war on Germany on '
        '**3 August 1914**, following Germany\'s invasion of neutral Belgium. '
        'France suffered over **1.3 million** military deaths and the Western '
        'Front scarred its northern landscape with trenches.\n\n'
        'After the liberation of France in 1944 (World War II), '
        'General **Charles de Gaulle** established the **Fifth Republic** '
        'in **1958**, drafting a new constitution that gave the president '
        'much stronger powers. De Gaulle became the **first President** '
        'of the Fifth Republic in **January 1959**. He had previously '
        'led the **Free French forces from London** during WWII.\n\n'
        'France\'s parliament is bicameral. The lower house is the '
        '**Assemblée Nationale** (National Assembly), with **577 deputies** '
        'elected by direct popular vote. It meets in the **Palais Bourbon** in Paris. '
        'The upper house is the **Sénat** (Senate).',
    keyTerms: [
      'WWI 3 August 1914', 'de Gaulle', 'Fifth Republic 1958', 'President Jan 1959',
      'Assemblée Nationale', '577 deputies', 'Palais Bourbon', 'Sénat',
    ],
  ),
  BriefingTopic(
    topicTag: 'geography',
    title: 'French Geography',
    body:
        'The **Seine** is the river that flows through the heart of Paris, '
        'stretching **775 km** across northern France. '
        'It divides Paris into the **Left Bank** (Rive Gauche, south) '
        'and the **Right Bank** (Rive Droite, north).\n\n'
        'The **Île de la Cité** — an island in the middle of the Seine — '
        'is where the **Parisii** tribe originally settled, making it the '
        'birthplace of Paris. **Notre-Dame Cathedral** stands on this island.\n\n'
        'France\'s longest river is the **Loire** (1,006 km), but the Seine '
        'is far more famous because of Paris.',
    keyTerms: [
      'Seine', '775 km', 'Left Bank', 'Right Bank', 'Île de la Cité', 'Parisii', 'Notre-Dame',
    ],
  ),
  BriefingTopic(
    topicTag: 'medieval',
    title: 'Medieval France',
    body:
        '**Joan of Arc** (Jeanne d\'Arc) was a teenage peasant girl from Domrémy '
        'who claimed to hear divine voices commanding her to save France '
        'from English domination during the **Hundred Years\' War**.\n\n'
        'She rallied French forces and led them to lift the '
        '**Siege of Orléans** in 1429, then escorted **Charles VII** '
        'to his coronation at **Reims** — the traditional crowning city of French kings.\n\n'
        'Captured by the Burgundian allies of England, she was tried as a heretic '
        'and burned at the stake in the **market square of Rouen** on '
        '**30 May 1431**, aged about **19**. '
        'She was later declared a saint and remains France\'s national heroine.',
    keyTerms: [
      'Joan of Arc', 'Orléans', 'Charles VII', 'Reims', 'Rouen 30 May 1431', 'age 19',
    ],
  ),
];

// ── Public constant ──────────────────────────────────────────────────

const Map<int, List<BriefingTopic>> kStageBriefings = {
  1: _greeceTopics,
  2: _ukTopics,
  3: _franceTopics,
};
