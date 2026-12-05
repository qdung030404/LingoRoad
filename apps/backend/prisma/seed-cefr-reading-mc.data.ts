import { CefrLevel, ItemType } from '@prisma/client';

export interface StandaloneReadingItemSeed {
  externalId: string;
  skillCode: string;
  cefrLevel: CefrLevel;
  type: ItemType;
  passage: string;
  prompt: string;
  options: [string, string, string, string];
  correctOption: string;
  explanation: string;
  irtA: number;
  irtB: number;
  irtC: number;
}

export const STANDALONE_READING_MC_ITEMS: StandaloneReadingItemSeed[] = [
  // A1 (5 items, irtB around -1.9 to -1.3)
  {
    externalId: 'cefr-read-mc-a1-001',
    skillCode: 'reading.notice',
    cefrLevel: CefrLevel.A1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'City Library Notice: Open Monday to Saturday, 8:30 a.m. to 6:00 p.m. Closed on Sunday. Please return books before the desk closes at 5:45 p.m.',
    prompt: 'When does the book return desk close?',
    options: ['At 5:45 p.m.', 'At 6:00 p.m.', 'At 8:30 a.m.', 'Only on Sunday'],
    correctOption: 'At 5:45 p.m.',
    explanation:
      'Thông báo ghi rõ quầy trả sách đóng lúc 5:45 p.m. (trước giờ đóng cửa thư viện 6:00 p.m.).',
    irtA: 1.0,
    irtB: -1.8,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a1-002',
    skillCode: 'reading.message',
    cefrLevel: CefrLevel.A1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Hi Tom, I am at the train station now. My train is 15 minutes late, so I will arrive at your house at 7:15 instead of 7:00. See you soon! - Mia',
    prompt: 'What time will Mia reach Tom’s house?',
    options: ['6:45', '7:00', '7:15', '7:30'],
    correctOption: '7:15',
    explanation:
      'Mia nhắn tàu trễ 15 phút nên cô ấy sẽ đến lúc 7:15 thay vì 7:00.',
    irtA: 1.0,
    irtB: -1.7,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a1-003',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.A1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Green Cafe Menu: Hot Coffee $3, Iced Tea $2, Orange Juice $4, Cheese Sandwich $5. Free water with any sandwich!',
    prompt: 'How much do you pay for a Cheese Sandwich and water?',
    options: ['$3', '$5', '$7', '$9'],
    correctOption: '$5',
    explanation:
      'Thực đơn ghi rõ nước lọc miễn phí khi gọi kèm bánh mì kẹp, nên chỉ trả $5 cho Cheese Sandwich.',
    irtA: 1.05,
    irtB: -1.6,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a1-004',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.A1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'My brother Ben works in a hospital as a nurse. He starts work at 6:00 a.m. and goes to work by bicycle because his apartment is only ten minutes away.',
    prompt: 'How does Ben travel to the hospital?',
    options: ['By bus', 'By bicycle', 'By car', 'On foot'],
    correctOption: 'By bicycle',
    explanation:
      'Đoạn văn cho biết Ben đi làm bằng xe đạp (goes to work by bicycle).',
    irtA: 1.0,
    irtB: -1.5,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a1-005',
    skillCode: 'reading.notice',
    cefrLevel: CefrLevel.A1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Park Pool Rules: No running near the water. Children under 10 must swim with an adult. Bring your own towel. Lockers cost $1.',
    prompt: 'What must visitors bring themselves?',
    options: ['A locker key', 'A swim cap', 'A towel', 'A ticket'],
    correctOption: 'A towel',
    explanation:
      'Nội quy hồ bơi ghi: "Bring your own towel" (tự mang theo khăn tắm).',
    irtA: 1.05,
    irtB: -1.4,
    irtC: 0.25,
  },

  // A2 (6 items, irtB around -1.0 to -0.4)
  {
    externalId: 'cefr-read-mc-a2-001',
    skillCode: 'reading.email',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Dear Guests, Please note that the hotel elevator on the east side will be repaired tomorrow from 9:00 a.m. to 1:00 p.m. You can use the west elevator or the main stairs during this time. Breakfast will still be served as usual on the second floor.',
    prompt: 'Why is the hotel sending this message to guests?',
    options: [
      'Breakfast has moved to another floor',
      'One elevator will be out of service in the morning',
      'The main stairs are closed for painting',
      'Guests need to check out before 1:00 p.m.',
    ],
    correctOption: 'One elevator will be out of service in the morning',
    explanation:
      'Thông báo nhắc thang máy phía đông sẽ được sửa từ 9:00 sáng đến 1:00 trưa ngày mai.',
    irtA: 1.1,
    irtB: -0.95,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a2-002',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Last month, Linh decided to learn cooking because she moved to a new city for her job. At first, she burnt rice twice, but after watching short video lessons every weekend, she can now prepare three healthy dishes for dinner.',
    prompt: 'How did Linh improve her cooking?',
    options: [
      'She took an evening class at a restaurant',
      'She watched short video lessons on weekends',
      'Her coworker cooked dinner with her every day',
      'She bought a new recipe book at work',
    ],
    correctOption: 'She watched short video lessons on weekends',
    explanation:
      'Đoạn văn nêu rõ Linh cải thiện nhờ xem các bài học video ngắn vào mỗi cuối tuần.',
    irtA: 1.1,
    irtB: -0.85,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a2-003',
    skillCode: 'reading.notice',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Sunny Bookstore Sale: All travel guides and dictionaries are 30% off this Friday and Saturday. Children’s storybooks are buy two, get one free. Discounts do not apply to school textbooks.',
    prompt: 'Which item is NOT included in any weekend discount?',
    options: [
      'Travel guides',
      'Dictionaries',
      'School textbooks',
      'Children’s storybooks',
    ],
    correctOption: 'School textbooks',
    explanation:
      'Câu cuối ghi rõ chương trình giảm giá không áp dụng cho sách giáo khoa (school textbooks).',
    irtA: 1.15,
    irtB: -0.75,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a2-004',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'To save money on electricity, the Tran family started drying their clothes outside in the sun instead of using an electric dryer. Within two months, their monthly energy bill dropped by nearly twenty percent.',
    prompt: 'What happened after the family changed how they dried clothes?',
    options: [
      'Their clothes took two days to dry',
      'They bought a larger electric dryer',
      'Their electricity bill became much lower',
      'They stopped doing laundry in winter',
    ],
    correctOption: 'Their electricity bill became much lower',
    explanation:
      'Nhờ phơi đồ ngoài nắng thay vì dùng máy sấy, hóa đơn tiền điện hằng tháng giảm gần 20%.',
    irtA: 1.1,
    irtB: -0.65,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a2-005',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'The Saturday street market usually opens at 7:00 a.m., when farmers bring fresh vegetables and flowers. If you want the cheapest prices, however, locals suggest arriving after 11:30 a.m., right before sellers pack up their stalls.',
    prompt: 'When should shoppers visit for the lowest prices?',
    options: [
      'Before 7:00 a.m.',
      'Between 8:00 and 9:00 a.m.',
      'After 11:30 a.m.',
      'On Sunday afternoon',
    ],
    correctOption: 'After 11:30 a.m.',
    explanation:
      'Người dân khuyên đến sau 11:30 trưa ngay trước khi tiểu thương dọn hàng để mua được giá rẻ nhất.',
    irtA: 1.15,
    irtB: -0.55,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-a2-006',
    skillCode: 'reading.email',
    cefrLevel: CefrLevel.A2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Hi Sara, Thanks for inviting me to the cinema tonight. Unluckily, my manager asked me to stay until 6:30 p.m. to finish a report, so I might miss the start of the 6:45 movie. Shall we pick the 8:15 show instead? - Kevin',
    prompt: 'What does Kevin suggest to Sara?',
    options: [
      'Meeting at his office after work',
      'Going to the later movie at 8:15',
      'Watching a movie at home tomorrow',
      'Buying tickets for the 6:45 show',
    ],
    correctOption: 'Going to the later movie at 8:15',
    explanation:
      'Kevin phải làm muộn tới 6:30 nên gợi ý đổi sang suất chiếu 8:15.',
    irtA: 1.15,
    irtB: -0.45,
    irtC: 0.25,
  },

  // B1 (6 items, irtB around -0.1 to +0.5)
  {
    externalId: 'cefr-read-mc-b1-001',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Several libraries in Europe have opened "Repair Cafes" where residents bring broken toasters, bicycles, or torn jackets instead of throwing them away. Volunteers guide owners step by step so they can fix items themselves and pass those practical skills on.',
    prompt: 'What is the main goal of Repair Cafes inside libraries?',
    options: [
      'To sell second-hand electronics at low prices',
      'To teach residents how to repair items instead of discarding them',
      'To replace old library books with DIY manuals',
      'To train professional engineers for factory jobs',
    ],
    correctOption:
      'To teach residents how to repair items instead of discarding them',
    explanation:
      'Tình nguyện viên hướng dẫn người dân tự sửa đồ dùng hỏng thay vì vứt bỏ.',
    irtA: 1.2,
    irtB: -0.05,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b1-002',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Walking meetings are becoming common in creative agencies. Instead of sitting in conference rooms looking at slides, small teams walk through a quiet park for twenty minutes while discussing ideas. Research suggests gentle movement can spark fresh thinking, though note-taking remains inconvenient.',
    prompt: 'What drawback of walking meetings does the passage mention?',
    options: [
      'Employees get tired after ten minutes',
      'Parks are usually too noisy for team discussions',
      'It is awkward to take written notes while walking',
      'Managers cannot participate in small groups',
    ],
    correctOption: 'It is awkward to take written notes while walking',
    explanation:
      'Câu cuối chỉ ra hạn chế: việc ghi chép (note-taking) vẫn khá bất tiện khi đang đi bộ.',
    irtA: 1.2,
    irtB: 0.1,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b1-003',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'When Daniel opened his small bakery, he printed paper loyalty cards and gave a free pastry after ten visits. Six months later, he noticed many customers forgot their cards at home, so he switched to a phone-number system—which doubled repeat visits within eight weeks.',
    prompt: 'Why did repeat visits increase after Daniel changed the system?',
    options: [
      'Customers received a free pastry after every single purchase',
      'Customers no longer missed rewards because they left paper cards behind',
      'The bakery lowered prices on all morning coffee drinks',
      'Daniel sent daily text advertisements to everyone in the neighborhood',
    ],
    correctOption:
      'Customers no longer missed rewards because they left paper cards behind',
    explanation:
      'Trước đó nhiều khách hay quên thẻ giấy ở nhà; chuyển sang tích điểm theo số điện thoại giúp giải quyết bất tiện này.',
    irtA: 1.25,
    irtB: 0.2,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b1-004',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'To protect sea turtles during nesting season, coastal hotels have replaced bright white outdoor bulbs with low-level amber lights. Newly hatched turtles naturally head toward moonlight on the ocean, and white hotel lamps often confused them into crawling toward busy roads instead.',
    prompt: 'Why were bright white hotel lights dangerous for baby turtles?',
    options: [
      'They heated up the sand and damaged turtle eggs',
      'They attracted hungry seabirds onto the beach',
      'They misled baby turtles away from the ocean toward roads',
      'They prevented tourists from seeing the sea at night',
    ],
    correctOption: 'They misled baby turtles away from the ocean toward roads',
    explanation:
      'Đèn trắng làm rùa con nhầm hướng ánh trăng trên biển nên bò nhầm về phía đường xe cộ.',
    irtA: 1.25,
    irtB: 0.3,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b1-005',
    skillCode: 'reading.vocab_in_context',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Learning an instrument requires patience during the first few months. Beginners often feel frustrated when simple melodies sound uneven, yet daily fifteen-minute practice sessions gradually build finger control and confidence.',
    prompt: 'In this context, what does "uneven" mean?',
    options: [
      'Unsteady and not smooth',
      'Surprisingly loud',
      'Extremely fast',
      'Impossible to memorize',
    ],
    correctOption: 'Unsteady and not smooth',
    explanation:
      'Người mới tập chơi đàn thường cảm thấy giai điệu chưa đều đặn, mượt mà (uneven) trước khi kiểm soát được ngón tay.',
    irtA: 1.2,
    irtB: 0.4,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b1-006',
    skillCode: 'reading.purpose',
    cefrLevel: CefrLevel.B1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Many language learners spend hours memorizing isolated word lists, only to freeze during real conversations. Linguists recommend learning short phrases in context because the brain recalls how words fit together naturally under time pressure.',
    prompt: 'What advice do linguists give language learners?',
    options: [
      'Memorize longer lists of individual nouns daily',
      'Avoid speaking until grammar rules are mastered',
      'Study words inside natural phrases and situations',
      'Practice vocabulary only in silent reading tests',
    ],
    correctOption: 'Study words inside natural phrases and situations',
    explanation:
      'Các nhà ngôn ngữ khuyên học từ theo cụm trong ngữ cảnh để não bộ dễ nhớ và phản xạ khi giao tiếp thật.',
    irtA: 1.25,
    irtB: 0.48,
    irtC: 0.25,
  },

  // B2 (6 items, irtB around +0.8 to +1.4)
  {
    externalId: 'cefr-read-mc-b2-001',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Supermarkets frequently place fresh bakery ovens near the store entrance even though bread yields lower profit margins than packaged goods. Sensory studies reveal that the warm aroma encourages shoppers to linger longer and perceive the entire store as fresher, subtly lifting total basket spending.',
    prompt: 'Why do supermarkets position bakery ovens near the entrance?',
    options: [
      'Bakery items generate the highest profit per square meter',
      'Ventilation systems are easiest to install near front doors',
      'The pleasant smell creates a positive impression that boosts overall sales',
      'Shoppers prefer buying bread last so it does not get crushed',
    ],
    correctOption:
      'The pleasant smell creates a positive impression that boosts overall sales',
    explanation:
      'Dù biên lợi nhuận bánh mì thấp hơn hàng đóng gói, mùi bánh nướng tạo cảm giác tươi mới khiến khách nán lại lâu và mua nhiều hơn.',
    irtA: 1.35,
    irtB: 0.85,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b2-002',
    skillCode: 'reading.main_idea',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Critics once predicted that e-books would render printed paperbacks obsolete within a decade. Instead, print sales proved surprisingly resilient among younger readers, who report that physical books reduce screen fatigue and make it easier to remember where key ideas appeared on the page.',
    prompt: 'What explains the continued popularity of printed books according to the text?',
    options: [
      'E-readers have become far more expensive than paperbacks',
      'Printed pages cause less eye strain and aid spatial recall',
      'Publishers stopped releasing new novels in digital formats',
      'Younger readers rarely use tablets or smartphones',
    ],
    correctOption:
      'Printed pages cause less eye strain and aid spatial recall',
    explanation:
      'Độc giả trẻ cho biết sách giấy giúp giảm mỏi mắt vì màn hình và dễ nhớ vị trí ý chính trên trang sách.',
    irtA: 1.35,
    irtB: 0.95,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b2-003',
    skillCode: 'reading.attitude',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'While congestion charges in city centers initially trigger fierce opposition from motorists, longitudinal traffic data from Stockholm and Milan tells a nuanced story: once drivers experience faster commutes and cleaner air funded by the tolls, public approval consistently rises above pre-launch levels.',
    prompt: 'How does public opinion in Stockholm and Milan change over time?',
    options: [
      'Opposition grows stronger as drivers abandon public transit',
      'Residents remain permanently divided over ticket costs',
      'Support increases once visible traffic and air improvements appear',
      'Motorists protest until the toll cameras are switched off',
    ],
    correctOption:
      'Support increases once visible traffic and air improvements appear',
    explanation:
      'Khi người dân thấy đường thông thoáng và không khí sạch hơn nhờ nguồn thu phí, tỷ lệ ủng hộ vượt mức trước khi triển khai.',
    irtA: 1.4,
    irtB: 1.05,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b2-004',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'In deep-sea ecosystems far below sunlight, microbes survive around hydrothermal vents not through photosynthesis, but chemosynthesis—converting chemical energy from hydrogen sulfide into nutrients. This discovery overturned textbooks that once assumed sunlight was indispensable for complex food webs.',
    prompt: 'Why was the discovery around hydrothermal vents scientifically significant?',
    options: [
      'It proved ocean plants can grow without water pressure',
      'It showed ecosystems can thrive independently of solar energy',
      'It revealed that sunlight reaches deeper ocean floors than measured',
      'It demonstrated that hydrogen sulfide destroys marine bacteria',
    ],
    correctOption:
      'It showed ecosystems can thrive independently of solar energy',
    explanation:
      'Phát hiện này bác bỏ giả định cũ rằng ánh sáng mặt trời là điều kiện bắt buộc cho chuỗi thức ăn phức tạp.',
    irtA: 1.4,
    irtB: 1.15,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b2-005',
    skillCode: 'reading.cohesion',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Remote work promises geographic freedom, yet some junior employees quietly struggle without informal office observation. Observing how senior colleagues handle tense client calls or prioritize messy requests provides tacit mentorship that scheduled video check-ins rarely replicate.',
    prompt: 'What does "tacit mentorship" refer to in this passage?',
    options: [
      'Formal performance evaluations written every quarter',
      'Unspoken learning gained by watching experienced peers in action',
      'Mandatory training manuals assigned during onboarding',
      'Private chat messages exchanged during video conferences',
    ],
    correctOption:
      'Unspoken learning gained by watching experienced peers in action',
    explanation:
      '"Tacit mentorship" chỉ sự học hỏi ngầm thông qua việc quan sát trực tiếp đồng nghiệp lâu năm xử lý công việc thực tế.',
    irtA: 1.45,
    irtB: 1.25,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-b2-006',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.B2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Adding extra highway lanes is often championed as the quickest cure for gridlock. Transportation economists, however, observe a paradox known as "induced demand": wider roads temporarily ease delays, prompting more people to drive or move farther away until congestion returns to its former ceiling.',
    prompt: 'What does the "induced demand" paradox imply about widening highways?',
    options: [
      'Wider highways permanently eliminate traffic jams in suburbs',
      'Expanded road capacity attracts additional drivers, recreating congestion',
      'Drivers switch from cars to trains whenever highways are repaired',
      'Highway tolls are less effective than wider asphalt roads',
    ],
    correctOption:
      'Expanded road capacity attracts additional drivers, recreating congestion',
    explanation:
      'Nhu cầu phát sinh khiến đường rộng thêm lại thu hút thêm nhiều người lái xe hoặc chuyển ra xa hơn, cuối cùng kẹt xe quay lại.',
    irtA: 1.45,
    irtB: 1.35,
    irtC: 0.25,
  },

  // C1 (8 items, irtB around +1.6 to +2.1)
  {
    externalId: 'cefr-read-mc-c1-001',
    skillCode: 'reading.argument',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Public dashboards displaying school test averages are frequently hailed as instruments of accountability. Yet organizational theorists warn of Goodhart’s Law: once a metric becomes a high-stakes target, institutions inevitably optimize for the proxy rather than the underlying educational mission—narrowing curricula at the expense of curiosity.',
    prompt: 'What cautionary point is the author making through Goodhart’s Law?',
    options: [
      'Public test dashboards improve teacher motivation across all subjects',
      'Overemphasizing measurable scores distorts behavior away from genuine learning',
      'Schools should stop administering standardized assessments altogether',
      'Parents rarely understand statistical averages published by districts',
    ],
    correctOption:
      'Overemphasizing measurable scores distorts behavior away from genuine learning',
    explanation:
      'Khi chỉ số điểm trở thành mục tiêu áp lực cao, nhà trường tối ưu cho con số thay vì mục tiêu giáo dục thực chất.',
    irtA: 1.5,
    irtB: 1.6,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-002',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'For decades, conservationists framed wetlands primarily as scenic habitats for migratory birds—a framing that struggled to compete against lucrative coastal real-estate proposals. Recently, municipal planners have reframed marshes as natural flood-mitigation infrastructure, translating ecological preservation directly into avoided insurance payouts.',
    prompt: 'Why did municipal planners shift how they describe wetlands?',
    options: [
      'Migratory bird populations have fully recovered along coastlines',
      'Framing marshes in economic risk-reduction terms strengthens policy backing',
      'Real-estate developers now prefer building homes on marshland',
      'Insurance firms refused to cover coastal birds against floods',
    ],
    correctOption:
      'Framing marshes in economic risk-reduction terms strengthens policy backing',
    explanation:
      'Diễn giải đầm lầy như hạ tầng chống lũ quy đổi ra chi phí bảo hiểm tiết kiệm được giúp tăng sức thuyết phục chính sách.',
    irtA: 1.55,
    irtB: 1.68,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-003',
    skillCode: 'reading.rhetoric',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Architectural preservationists face a delicate dilemma in historic quarters. Freezing every facade in amber risks turning vibrant neighborhoods into sterile open-air museums for tourists, whereas unbridled commercial redevelopment erases the very texture that gave the district its civic identity.',
    prompt: 'What does the phrase "freezing every facade in amber" suggest?',
    options: [
      'Covering historic stonework with protective glass panels',
      'Preserving buildings so rigidly that daily community life stagnates',
      'Restoring medieval windows using traditional yellow glass',
      'Replacing brick facades with cheaper modern materials',
    ],
    correctOption:
      'Preserving buildings so rigidly that daily community life stagnates',
    explanation:
      'Ẩn dụ "đóng băng trong hổ phách" phê phán lối bảo tồn cứng nhắc biến khu phố thành bảo tàng tĩnh lặng thiếu sức sống.',
    irtA: 1.5,
    irtB: 1.75,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-004',
    skillCode: 'reading.argument',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Automated translation tools have lowered barriers for casual travel, prompting skepticism toward long-term foreign-language study. However, bilingualism researchers note that algorithmic fluency merely extracts transactional meaning; it cannot cultivate the cognitive flexibility and cultural empathy forged by grappling with unfamiliar idioms.',
    prompt: 'Which limitation of automated translation is emphasized in the passage?',
    options: [
      'Software frequently crashes when translating regional accents',
      'Machines handle surface transactions but miss deeper cognitive and cultural nuance',
      'Travelers spend more time typing prompts than talking to locals',
      'Translation apps discourage engineers from studying linguistics',
    ],
    correctOption:
      'Machines handle surface transactions but miss deeper cognitive and cultural nuance',
    explanation:
      'AI chỉ xử lý nghĩa giao dịch bề mặt, không tạo ra tư duy linh hoạt và sự thấu cảm văn hóa như khi tự học ngôn ngữ.',
    irtA: 1.55,
    irtB: 1.82,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-005',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Scientific breakthroughs are often retrospectively narrated as linear epiphanies, obscuring the blind alleys and serendipitous errors that shaped them. Publishing null results—experiments that fail to confirm a hypothesis—rarely earns prestige, yet suppressing negative findings wastes vast research budgets as independent labs repeat identical dead ends.',
    prompt: 'According to the author, what consequence follows from under-publishing null results?',
    options: [
      'Journals receive too many short theoretical essays',
      'Different research teams unknowingly duplicate unsuccessful experiments',
      'Scientists fabricate positive outcomes to secure laboratory funding',
      'Textbooks become overly technical for undergraduate students',
    ],
    correctOption:
      'Different research teams unknowingly duplicate unsuccessful experiments',
    explanation:
      'Không công bố kết quả âm tính khiến các nhóm nghiên cứu khác lặp lại cùng một ngõ cụt tốn kém ngân sách.',
    irtA: 1.6,
    irtB: 1.9,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-006',
    skillCode: 'reading.detail',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Microgrid energy projects allow rural villages to generate solar power locally without waiting years for national transmission lines. Nevertheless, engineers stress that hardware alone is brittle: unless local technicians receive funded training for inverter diagnostics and battery maintenance, systems routinely fall silent within three years.',
    prompt: 'What factor most threatens the longevity of rural microgrids?',
    options: [
      'Insufficient sunlight during monsoon seasons',
      'Resistance from national electricity utility companies',
      'Absence of sustained local technical capacity for upkeep',
      'High shipping tariffs on imported solar panels',
    ],
    correctOption:
      'Absence of sustained local technical capacity for upkeep',
    explanation:
      'Thiếu kỹ thuật viên địa phương được đào tạo và cấp kinh phí bảo trì khiến hệ thống nhanh xuống cấp sau vài năm.',
    irtA: 1.55,
    irtB: 1.96,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-007',
    skillCode: 'reading.attitude',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'While nostalgia portrays nineteenth-century craftsmanship as unhurried perfection, economic historians caution against romanticizing pre-industrial labor. Artisans endured grueling hours, toxic dyes, and razor-thin margins; modern consumers rightly value handmade quality, provided admiration does not blind us to historical hardship.',
    prompt: 'What is the writer’s stance toward nineteenth-century craftsmanship?',
    options: [
      'Outright dismissal of handmade goods in favor of factory output',
      'Appreciation tempered by realism about harsh working conditions',
      'Unqualified admiration for the healthy lifestyle of early artisans',
      'Skepticism that modern consumers care about production ethics',
    ],
    correctOption:
      'Appreciation tempered by realism about harsh working conditions',
    explanation:
      'Tác giả trân trọng chất lượng thủ công nhưng nhắc không nên lãng mạn hóa quá mức vì điều kiện lao động xưa rất khắc nghiệt.',
    irtA: 1.6,
    irtB: 2.04,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c1-008',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.C1,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Subscription pricing shifted software from one-off purchases to perpetual access, promising seamless updates. Yet critics note an unintended asymmetry: when vendors deprecate cloud features or alter licensing terms unilaterally, users who paid for years retain neither ownership nor an archival version of their workflows.',
    prompt: 'What criticism of subscription software does the passage highlight?',
    options: [
      'Initial upfront fees exceed the cost of perpetual licenses',
      'Updates arrive too slowly to fix security vulnerabilities',
      'Long-term subscribers lack durable ownership if terms or services change',
      'Offline desktop tools cannot read modern cloud documents',
    ],
    correctOption:
      'Long-term subscribers lack durable ownership if terms or services change',
    explanation:
      'Người dùng trả phí dài hạn vẫn không có quyền sở hữu hay phiên bản lưu trữ độc lập khi nhà cung cấp đơn phương thay đổi.',
    irtA: 1.6,
    irtB: 2.1,
    irtC: 0.25,
  },

  // C2 (6 items, irtB around +2.2 to +2.6)
  {
    externalId: 'cefr-read-mc-c2-001',
    skillCode: 'reading.argument',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Legal scholars distinguish between "formal equality" before a statute and "substantive equity" in lived outcomes. A rule framed in impeccably neutral prose—prohibiting both billionaires and the unhoused from sleeping beneath bridges—achieves formal symmetry only by studiously ignoring the asymmetrical material conditions that render the prohibition innocuous to one group and punitive to the other.',
    prompt: 'Why does the author cite the bridge-sleeping example?',
    options: [
      'To argue that municipal ordinances should be written in simpler language',
      'To illustrate how facially neutral laws can produce lopsided real-world burdens',
      'To demonstrate that urban homelessness requires stricter policing statutes',
      'To contrast criminal law procedures with civil property disputes',
    ],
    correctOption:
      'To illustrate how facially neutral laws can produce lopsided real-world burdens',
    explanation:
      'Ví dụ cho thấy quy định nghe trung lập về hình thức lại tác động bất cân xứng nghiêm trọng trong điều kiện vật chất khác nhau.',
    irtA: 1.7,
    irtB: 2.22,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c2-002',
    skillCode: 'reading.rhetoric',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Historiography rarely suffers from an absence of archives; rather, it contends with the seduction of coherence. Faced with fragmentary correspondence, chroniclers feel an almost irresistible pull to smooth away contradictions into a tidy arc of inevitability, mistaking narrative polish for explanatory rigor.',
    prompt: 'What intellectual hazard in historical writing does the passage critique?',
    options: [
      'Destroying damaged manuscripts during archive digitization',
      'Over-interpreting obscure letters written by minor officials',
      'Imposing neat causal storylines onto messy, contradictory evidence',
      'Focusing excessively on economic statistics over personal diaries',
    ],
    correctOption:
      'Imposing neat causal storylines onto messy, contradictory evidence',
    explanation:
      'Tác giả phê phán xu hướng "là phẳng" mâu thuẫn thành một câu chuyện trơn tru tất yếu, đánh đồng độ mượt văn phong với tính chặt chẽ giải thích.',
    irtA: 1.7,
    irtB: 2.3,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c2-003',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'In epistemic philosophy, "testimonial injustice" occurs when prejudice deflates the credibility accorded to a speaker’s word independently of evidence. Crucially, the harm is twofold: the speaker is wronged in their capacity as a knower, while the community impoverishes its own collective inquiry by discounting valid testimony.',
    prompt: 'According to the passage, why is testimonial injustice damaging beyond the individual speaker?',
    options: [
      'It forces courts to hire additional expert witnesses at public expense',
      'It deprives the broader group of accurate information needed for understanding',
      'It encourages speakers to exaggerate claims in order to gain attention',
      'It weakens written legal contracts between academic institutions',
    ],
    correctOption:
      'It deprives the broader group of accurate information needed for understanding',
    explanation:
      'Ngoài tổn hại cho người nói, cộng đồng cũng tự làm nghèo tri thức chung khi bỏ qua lời chứng xác đáng do định kiến.',
    irtA: 1.75,
    irtB: 2.38,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c2-004',
    skillCode: 'reading.argument',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Proponents of algorithmic governance contend that automated risk-scoring purges human capriciousness from public decisions. Yet detractors counter that statistical models merely launder historical bias through mathematical opacity: because training datasets encode past disparities, the resulting outputs appear dispassionately objective while perpetuating entrenched inequities.',
    prompt: 'What is the core of the detractors’ metaphor "launder historical bias"?',
    options: [
      'Algorithms automatically erase outdated demographic columns from records',
      'Predictive math disguises inherited prejudices as neutral, objective facts',
      'Statisticians intentionally manipulate equations to favor wealthy districts',
      'Automated systems require cleaner server cooling infrastructure than offices',
    ],
    correctOption:
      'Predictive math disguises inherited prejudices as neutral, objective facts',
    explanation:
      'Mô hình thống kê kế thừa chênh lệch trong dữ liệu quá khứ nhưng khoác lớp vỏ toán học khách quan khó truy vấn.',
    irtA: 1.75,
    irtB: 2.45,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c2-005',
    skillCode: 'reading.attitude',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Literary translation inhabits an inescapable paradox: absolute fidelity to lexical syntax often yields wooden, unidiomatic prose that betrays the original’s cadence, whereas untethered domestication risks flattening culturally rooted references into bland familiarity. The finest translators therefore negotiate an honorable treason, sacrificing letter to preserve resonance.',
    prompt: 'How does the author characterize exceptional literary translation?',
    options: [
      'Strict word-for-word preservation of grammatical clauses',
      'Complete replacement of foreign idioms with domestic slang',
      'A deliberate trade-off that prioritizes tonal impact over literalism',
      'Adding extensive footnotes so readers decipher every metaphor',
    ],
    correctOption:
      'A deliberate trade-off that prioritizes tonal impact over literalism',
    explanation:
      'Dịch giả giỏi chấp nhận "sự phản bội đáng kính" — hy sinh từng con chữ máy móc để giữ lại âm hưởng và tinh thần tác phẩm.',
    irtA: 1.7,
    irtB: 2.52,
    irtC: 0.25,
  },
  {
    externalId: 'cefr-read-mc-c2-006',
    skillCode: 'reading.inference',
    cefrLevel: CefrLevel.C2,
    type: ItemType.MULTIPLE_CHOICE,
    passage:
      'Ecological economists warn against treating Gross Domestic Product as an all-purpose barometer of national welfare. GDP dutifully tallies expenditures on oil-spill cleanups and hurricane reconstruction as economic expansion, while assigning zero ledger value to intact mangrove forests that buffer coastlines—rendering ecological depletion invisible until collapse triggers costly remediation.',
    prompt: 'What blind spot of GDP accounting does the passage expose?',
    options: [
      'It omits government spending on disaster response and infrastructure',
      'It counts post-disaster spending as growth while ignoring natural capital intactness',
      'It systematically underestimates revenues from coastal tourism',
      'It refuses to track inflation across agricultural commodities',
    ],
    correctOption:
      'It counts post-disaster spending as growth while ignoring natural capital intactness',
    explanation:
      'GDP ghi nhận chi phí khắc phục thảm họa như tăng trưởng nhưng bỏ qua giá trị hệ sinh thái nguyên vẹn bảo vệ con người.',
    irtA: 1.75,
    irtB: 2.6,
    irtC: 0.25,
  },
];
