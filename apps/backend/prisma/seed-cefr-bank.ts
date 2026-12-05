import "dotenv/config";
import {
  Prisma,
  PrismaClient,
  AssessmentSkill,
  CefrLevel,
  ItemType,
  ItemUsageScope,
} from "@prisma/client";
import { STANDALONE_READING_MC_ITEMS } from "./seed-cefr-reading-mc.data";

export const CEFR_SEED_VERSION = "cefr-v1";

export async function seedCefrBank(
  prisma: PrismaClient,
): Promise<{ groupsCount: number; itemsCount: number }> {
  let groupsCount = 0;

  // ==========================================
  // 1. READING: Grouped Items (Passage + Questions) - Level B1 (Part 3)
  // ==========================================
  const readingGroupB1 = await prisma.assessmentItemGroup.upsert({
    where: { id: "11111111-1111-4111-8111-111111111111" },
    update: {},
    create: {
      id: "11111111-1111-4111-8111-111111111111",
      skill: AssessmentSkill.READING,
      title: "The Rise of Urban Farming in Modern Cities",
      cefrLevel: CefrLevel.B1,
      partNumber: 3,
      passage: `Urban farming has become an increasingly popular trend in major cities around the globe. As urban populations continue to expand, finding sustainable ways to produce fresh food close to consumers has turned into a necessity. Rooftop gardens, vertical farming units, and community plots are transforming unused concrete spaces into productive green areas.\n\nSupporters highlight numerous benefits. Firstly, local food production drastically reduces "food miles"—the distance food travels from farm to plate—thereby cutting transportation emissions. Secondly, city dwellers gain better access to nutritious produce. Moreover, community gardens foster social bonds among neighbors who work together.\n\nHowever, significant challenges persist. Space in metropolitan areas is notoriously expensive, and high initial setup costs for specialized vertical farming equipment can discourage investment. Nevertheless, with ongoing technological advancements, urban agriculture promises to be a vital component of future green cities.`,
      usageScope: ItemUsageScope.ALL,
    },
  });
  groupsCount++;

  const readingItemsB1 = [
    {
      externalId: "cefr-read-b1-001",
      skillCode: "reading.skimming",
      cefrLevel: CefrLevel.B1,
      type: ItemType.MULTIPLE_CHOICE,
      prompt: "What is the main topic of the passage?",
      options: [
        "The financial problems of modern farmers",
        "The growth, benefits, and challenges of urban agriculture",
        "How to build rooftop gardens in suburban areas",
        "The history of food transportation emissions",
      ],
      correctOption:
        "The growth, benefits, and challenges of urban agriculture",
      explanation:
        "Đoạn văn giới thiệu xu hướng nông nghiệp đô thị, nêu các lợi ích giảm khí thải, gắn kết cộng đồng và những thách thức về chi phí.",
      irtA: 1.1,
      irtB: 0.1,
      irtC: 0.25,
    },
    {
      externalId: "cefr-read-b1-002",
      skillCode: "reading.skimming",
      cefrLevel: CefrLevel.B1,
      type: ItemType.MULTIPLE_CHOICE,
      prompt: 'According to the text, what does "food miles" refer to?',
      options: [
        "The speed at which food is transported",
        "The distance food travels from farm to consumer",
        "The cost of buying food in city supermarkets",
        "The amount of food eaten per person each year",
      ],
      correctOption: "The distance food travels from farm to consumer",
      explanation:
        'Trong bài nêu rõ: "food miles—the distance food travels from farm to plate".',
      irtA: 1.2,
      irtB: -0.2,
      irtC: 0.25,
    },
    {
      externalId: "cefr-read-b1-003",
      skillCode: "reading.skimming",
      cefrLevel: CefrLevel.B1,
      type: ItemType.MULTIPLE_CHOICE,
      prompt: "What is mentioned as a major obstacle for urban farming?",
      options: [
        "Lack of interest from local residents",
        "Strict government regulations on pesticide use",
        "High setup expenses and expensive urban land",
        "A shortage of electricity in big cities",
      ],
      correctOption: "High setup expenses and expensive urban land",
      explanation:
        'Bài viết nêu: "Space in metropolitan areas is notoriously expensive, and high initial setup costs...".',
      irtA: 1.0,
      irtB: 0.2,
      irtC: 0.25,
    },
    {
      externalId: "cefr-read-b1-004",
      skillCode: "reading.skimming",
      cefrLevel: CefrLevel.B1,
      type: ItemType.GAP_FILL,
      prompt:
        "Complete the sentence: Urban agriculture helps transform unused _______ areas into productive gardens.",
      options: ["concrete", "wooden", "fertile", "deserted"],
      correctOption: "concrete",
      explanation:
        'Dựa vào câu: "transforming unused concrete spaces into productive green areas".',
      irtA: 1.3,
      irtB: 0.3,
      irtC: 0.25,
    },
  ];

  // ==========================================
  // 2. LISTENING: Grouped Items (Audio + Transcript + Questions) - Level B2 (Part 2)
  // ==========================================
  const listeningGroupB2 = await prisma.assessmentItemGroup.upsert({
    where: { id: "22222222-2222-4222-8222-222222222222" },
    update: {},
    create: {
      id: "22222222-2222-4222-8222-222222222222",
      skill: AssessmentSkill.LISTENING,
      title: "University Career Center Orientation Talk",
      cefrLevel: CefrLevel.B2,
      partNumber: 2,
      audioUrl:
        "https://cdn.lingoroad.com/media/audio/cefr/listening-b2-part2-talk.mp3",
      transcript: `Welcome everyone to the annual Career Development briefing. As final-year students, navigating the transition into the competitive job market can feel daunting. This semester, our department is launching three new initiatives. First, an automated AI resume critique tool that scans your CV for industry keywords. Second, monthly mock interviews conducted by alumni working in multinational tech companies. Finally, a series of networking sessions every Thursday evening. We strongly advise everyone to book appointments at least two weeks in advance, especially before the autumn recruitment fair starts in November.`,
      usageScope: ItemUsageScope.ALL,
    },
  });
  groupsCount++;

  const listeningItemsB2 = [
    {
      externalId: "cefr-list-b2-001",
      skillCode: "listening.detail",
      cefrLevel: CefrLevel.B2,
      type: ItemType.MULTIPLE_CHOICE,
      prompt: "Who is the speaker addressing in this orientation session?",
      options: [
        "First-year undergraduate students",
        "Final-year university students",
        "Alumni looking for academic staff positions",
        "Employers attending the job fair",
      ],
      correctOption: "Final-year university students",
      explanation:
        'Người nói bắt đầu bằng: "As final-year students, navigating the transition into the competitive job market...".',
      irtA: 1.1,
      irtB: 0.8,
      irtC: 0.25,
    },
    {
      externalId: "cefr-list-b2-002",
      skillCode: "listening.detail",
      cefrLevel: CefrLevel.B2,
      type: ItemType.MULTIPLE_CHOICE,
      prompt:
        "Which of the following is NOT one of the new initiatives mentioned?",
      options: [
        "An AI resume critique tool",
        "Guaranteed internship placements at tech companies",
        "Mock interviews with working alumni",
        "Thursday evening networking sessions",
      ],
      correctOption: "Guaranteed internship placements at tech companies",
      explanation:
        "Bài nói chỉ đề cập đến công cụ AI duyệt CV, phỏng vấn thử với cựu sinh viên, và các buổi giao lưu tối thứ Năm.",
      irtA: 1.3,
      irtB: 1.1,
      irtC: 0.25,
    },
    {
      externalId: "cefr-list-b2-003",
      skillCode: "listening.detail",
      cefrLevel: CefrLevel.B2,
      type: ItemType.MULTIPLE_CHOICE,
      prompt: "Why should students make appointments at least two weeks early?",
      options: [
        "The advisors take vacations during November",
        "High demand is expected before the autumn job fair",
        "It takes two weeks for the AI tool to process resumes",
        "University policy requires written permission from professors",
      ],
      correctOption: "High demand is expected before the autumn job fair",
      explanation:
        'Người nói giải thích: "book appointments at least two weeks in advance, especially before the autumn recruitment fair starts in November".',
      irtA: 1.2,
      irtB: 1.0,
      irtC: 0.25,
    },
  ];

  // ==========================================
  // 3. WRITING: Standalone Items (22 đề A1–C2, 6 nhóm chủ đề)
  // ==========================================
  const writingItems = [
    // A1 (4 đề, 25–45 từ)
    {
      externalId: "cefr-write-a1-001",
      skillCode: "writing.personal_note",
      cefrLevel: CefrLevel.A1,
      type: ItemType.ESSAY,
      prompt:
        "You just joined an English club. Write a short note (25-40 words) to introduce yourself: say your name and hometown, your job or study, and one hobby you enjoy.",
      rubricCriteria: {
        title: "Giới thiệu bản thân với câu lạc bộ",
        category: "STORY_DIARY",
        expectedPoints: [
          "Name and hometown",
          "Job or study",
          "Favorite hobby",
        ],
        taskAchievement:
          "Đủ 3 thông tin: tên & quê quán, công việc/học tập, và một sở thích cá nhân.",
        coherenceCohesion:
          "Câu ngắn gọn, thân thiện, liên kết bằng and, also.",
        lexicalResource:
          "Từ vựng cơ bản về bản thân, nghề nghiệp và sở thích bậc A1.",
        grammarAccuracy:
          "Chia đúng động từ to be và thì hiện tại đơn cơ bản.",
        targetGrammars: [
          "Động từ to be ở hiện tại đơn (I am, My name is)",
          "Thì hiện tại đơn tả sở thích (I like / I love + V-ing)",
          "Liên từ đơn giản (and, also)",
        ],
        wordCount: { min: 25, max: 40 },
      },
      irtA: 0.9,
      irtB: -1.6,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a1-002",
      skillCode: "writing.message_postcard",
      cefrLevel: CefrLevel.A1,
      type: ItemType.ESSAY,
      prompt:
        "Write a short message (25-40 words) to your friend Anna to invite her for coffee this Sunday: suggest the time, name the cafe, and ask if she can come.",
      rubricCriteria: {
        title: "Tin nhắn rủ bạn đi uống cà phê",
        category: "MESSAGE_NOTE",
        expectedPoints: [
          "Suggested time",
          "Cafe location",
          "Invitation question",
        ],
        taskAchievement:
          "Gợi ý rõ thời gian, tên quán cà phê và đặt câu hỏi rủ bạn tham gia.",
        coherenceCohesion:
          "Văn phong tin nhắn ngắn tự nhiên, mạch ý rõ ràng.",
        lexicalResource:
          "Từ vựng đơn giản về thời gian, địa điểm và đồ uống bậc A1.",
        grammarAccuracy:
          "Dùng đúng câu rủ rê và giới từ chỉ thời gian/địa điểm (on, at).",
        targetGrammars: [
          "Câu rủ rê đơn giản (Let's meet / Would you like to...?)",
          "Giới từ chỉ thời gian & địa điểm (on Sunday, at 9 a.m., at...)",
          "Câu hỏi có/không với động từ khuyết thiếu (Can you come?)",
        ],
        wordCount: { min: 25, max: 40 },
      },
      irtA: 0.9,
      irtB: -1.5,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a1-003",
      skillCode: "writing.message_postcard",
      cefrLevel: CefrLevel.A1,
      type: ItemType.ESSAY,
      prompt:
        "You are on a beach holiday with your family. Write a short postcard (30-45 words) to your friend: say where you are, describe the weather, and mention one activity you do every day.",
      rubricCriteria: {
        title: "Bưu thiếp kể về kỳ nghỉ biển",
        category: "MESSAGE_NOTE",
        expectedPoints: [
          "Holiday place",
          "Weather description",
          "Daily beach activity",
        ],
        taskAchievement:
          "Nêu đủ địa điểm nghỉ mát, thời tiết và một hoạt động hằng ngày.",
        coherenceCohesion:
          "Có lời chào đầu và lời kết ngắn kiểu bưu thiếp thân mật.",
        lexicalResource:
          "Từ vựng cơ bản về du lịch biển, thời tiết và hoạt động nghỉ dưỡng.",
        grammarAccuracy:
          "Sử dụng chính xác thì hiện tại tiếp diễn và hiện tại đơn.",
        targetGrammars: [
          "Thì hiện tại tiếp diễn (We are staying / I am having fun)",
          "Tính từ miêu tả thời tiết (sunny, warm, blue)",
          "Thì hiện tại đơn với trạng từ tần suất (every morning)",
        ],
        wordCount: { min: 30, max: 45 },
      },
      irtA: 0.95,
      irtB: -1.4,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a1-004",
      skillCode: "writing.personal_note",
      cefrLevel: CefrLevel.A1,
      type: ItemType.ESSAY,
      prompt:
        "Write a short diary entry (30-45 words) about your typical weekday: say what time you wake up, what you do in the morning and afternoon, and how you relax in the evening.",
      rubricCriteria: {
        title: "Một ngày thường nhật của tôi",
        category: "STORY_DIARY",
        expectedPoints: [
          "Wake-up time",
          "Daytime routine",
          "Evening relaxation",
        ],
        taskAchievement:
          "Trình bày đầy đủ lịch sinh hoạt từ sáng, chiều tới buổi tối.",
        coherenceCohesion:
          "Sắp xếp theo trình tự thời gian rõ ràng với từ nối cơ bản.",
        lexicalResource:
          "Từ vựng sinh hoạt hằng ngày và các buổi trong ngày bậc A1.",
        grammarAccuracy:
          "Chia đúng động từ ở thì hiện tại đơn kèm trạng từ tần suất.",
        targetGrammars: [
          "Thì hiện tại đơn tả thói quen (I wake up, I go to work)",
          "Trạng từ chỉ tần suất (usually, often, always)",
          "Từ nối trình tự thời gian (First, Then, After dinner)",
        ],
        wordCount: { min: 30, max: 45 },
      },
      irtA: 0.95,
      irtB: -1.3,
      irtC: 0.0,
    },

    // A2 (4 đề, 45–80 từ)
    {
      externalId: "cefr-write-a2-001",
      skillCode: "writing.transactional_letter",
      cefrLevel: CefrLevel.A2,
      type: ItemType.ESSAY,
      prompt:
        "You recently stayed at a hotel in Hanoi and left your jacket in the room. Write an email (60-80 words) to the hotel receptionist. In your email: say who you are and when you stayed, describe your jacket, and ask how you can get it back.",
      rubricCriteria: {
        title: "Email hỏi tìm áo khoác bỏ quên",
        category: "LETTER_EMAIL",
        expectedPoints: ["Identity", "Jacket description", "Retrieval method"],
        taskAchievement:
          "Viết đầy đủ 3 ý: thông tin lưu trú, miêu tả áo khoác, đề xuất cách nhận lại.",
        coherenceCohesion:
          "Có câu mở đầu và kết thúc thư lịch sự, liên kết cơ bản bằng and, but, because.",
        lexicalResource:
          "Sử dụng từ vựng chỉ màu sắc, đồ vật, ngày tháng phù hợp trình độ A2.",
        grammarAccuracy:
          "Sử dụng đúng thì quá khứ đơn (I stayed, I forgot) và câu hỏi đơn giản (Can you...?).",
        targetGrammars: [
          "Thì quá khứ đơn (Past Simple: stayed, forgot)",
          "Câu hỏi đề nghị lịch sự (Can you / Could you)",
          "Liên từ nối cơ bản (and, but, because)",
        ],
        wordCount: { min: 60, max: 80 },
      },
      irtA: 1.0,
      irtB: -0.9,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a2-002",
      skillCode: "writing.transactional_letter",
      cefrLevel: CefrLevel.A2,
      type: ItemType.ESSAY,
      prompt:
        "You cannot go to an English class tomorrow evening. Write an email (50-70 words) to your English teacher, Mr. David. In your email: explain why you cannot attend the class, ask what homework you need to prepare, and state when you will hand in the assignment.",
      rubricCriteria: {
        title: "Email xin nghỉ lớp tiếng Anh",
        category: "LETTER_EMAIL",
        expectedPoints: [
          "Reason for absence",
          "Ask for homework",
          "Submission promise",
        ],
        taskAchievement:
          "Đủ 3 yêu cầu: lý do vắng mặt, hỏi bài tập về nhà, hẹn ngày nộp bài tập.",
        coherenceCohesion:
          "Mở đầu và kết thúc thư lịch sự (Dear Mr. David, Sincerely...), liên từ đơn giản (because, so, and).",
        lexicalResource:
          "Từ vựng về trường lớp, sức khỏe hoặc lý do cá nhân phù hợp bậc A2 (fever, appointment, homework, submit).",
        grammarAccuracy:
          "Thì hiện tại đơn, tương lai đơn (I will, I cannot come), câu hỏi lịch sự (Could you please tell me...?).",
        targetGrammars: [
          "Thì tương lai đơn & khuyết thiếu (will, cannot)",
          "Câu hỏi lịch sự trang trọng (Could you please...?)",
          "Liên từ chỉ nguyên nhân kết quả (because, so)",
        ],
        wordCount: { min: 50, max: 70 },
      },
      irtA: 1.0,
      irtB: -0.8,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a2-003",
      skillCode: "writing.message_postcard",
      cefrLevel: CefrLevel.A2,
      type: ItemType.ESSAY,
      prompt:
        "A delivery will arrive at your apartment while you are at work tomorrow afternoon. Write a note (45-65 words) to your neighbor, Mrs. Lan: explain why you are away, ask if she can receive the parcel, and say when you will pick it up.",
      rubricCriteria: {
        title: "Lời nhắn nhờ hàng xóm nhận hộ bưu phẩm",
        category: "MESSAGE_NOTE",
        expectedPoints: [
          "Reason for being away",
          "Polite request for parcel",
          "Pick-up time",
        ],
        taskAchievement:
          "Giải thích lý do vắng nhà, nhờ nhận hộ bưu phẩm lịch sự và hẹn giờ lấy lại.",
        coherenceCohesion:
          "Bố cục lời nhắn ngắn gọn, lịch sự, liền mạch ý.",
        lexicalResource:
          "Từ vựng giao tiếp hàng xóm và giao nhận hàng phù hợp bậc A2.",
        grammarAccuracy:
          "Dùng chính xác câu nhờ vả lịch sự, mệnh đề thời gian và thì tương lai.",
        targetGrammars: [
          "Câu yêu cầu lịch sự (Could you please / Would you mind)",
          "Mệnh đề thời gian với while / when",
          "Thì tương lai với will / be going to",
        ],
        wordCount: { min: 45, max: 65 },
      },
      irtA: 1.05,
      irtB: -0.7,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-a2-004",
      skillCode: "writing.review_article",
      cefrLevel: CefrLevel.A2,
      type: ItemType.ESSAY,
      prompt:
        "Write a short review (55-75 words) of your favorite local restaurant for a food website: say where it is and what food it serves, explain why you like the atmosphere or service, and state who you recommend it to.",
      rubricCriteria: {
        title: "Đánh giá quán ăn yêu thích gần nhà",
        category: "REVIEW_ARTICLE",
        expectedPoints: [
          "Location and dishes",
          "Atmosphere and service",
          "Recommendation",
        ],
        taskAchievement:
          "Nêu địa chỉ & món ăn, nhận xét không gian/phục vụ và đối tượng khuyên dùng.",
        coherenceCohesion:
          "Liên kết câu tự nhiên, bố cục nhận xét rõ ràng cho người đọc.",
        lexicalResource:
          "Tính từ mô tả món ăn, giá cả và phong cách phục vụ ở mức A2.",
        grammarAccuracy:
          "Sử dụng đúng there is/are, so sánh hơn đơn giản và mẫu câu gợi ý.",
        targetGrammars: [
          "Cấu trúc miêu tả với there is / there are",
          "So sánh hơn cơ bản (fresher, cheaper than)",
          "Cụm từ đưa ra gợi ý (I recommend it to...)",
        ],
        wordCount: { min: 55, max: 75 },
      },
      irtA: 1.1,
      irtB: -0.6,
      irtC: 0.0,
    },

    // B1 (4 đề, 80–140 từ)
    {
      externalId: "cefr-write-b1-001",
      skillCode: "writing.transactional_letter",
      cefrLevel: CefrLevel.B1,
      type: ItemType.ESSAY,
      prompt:
        "An English-speaking friend named Alex is planning to visit your hometown next month and has asked for your advice. Write an email (80-120 words) to Alex. In your email: suggest the best time to visit and why, recommend at least two interesting places to see, and advise on what local food to try.",
      rubricCriteria: {
        title: "Email gợi ý du lịch quê hương cho bạn",
        category: "LETTER_EMAIL",
        expectedPoints: [
          "Best time to visit",
          "Two local attractions",
          "Recommended food",
        ],
        taskAchievement:
          "Đề cập đủ 3 ý: thời điểm du lịch lý tưởng kèm lý do, gợi ý ít nhất 2 địa điểm tham quan, và gợi ý món ăn địa phương nên thử.",
        coherenceCohesion:
          "Văn phong thân mật (Dear Alex / Hi Alex, Best wishes...), chuyển đoạn tự nhiên bằng từ nối (first, also, besides, if you have time).",
        lexicalResource:
          "Từ vựng về du lịch, phong cảnh, ẩm thực địa phương phù hợp bậc B1 (specialty, breathtaking, atmospheric, recommend).",
        grammarAccuracy:
          "Sử dụng câu đề xuất (You should, I suggest that, Why don't you), thì tương lai và hiện tại đơn chính xác.",
        targetGrammars: [
          "Mẫu câu gợi ý & khuyên nhủ (You should, Why don't you, I recommend)",
          "Câu điều kiện loại 1 (If you visit..., you will see...)",
          "Trạng từ chỉ thứ tự và bổ sung (First, Besides, In addition)",
        ],
        wordCount: { min: 80, max: 120 },
      },
      irtA: 1.2,
      irtB: 0.1,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b1-002",
      skillCode: "writing.transactional_letter",
      cefrLevel: CefrLevel.B1,
      type: ItemType.ESSAY,
      prompt:
        "You recently had a birthday dinner with your friends at a local restaurant, but you were very dissatisfied with the service and the food. Write a formal email (100-140 words) to the restaurant manager. In your email: state when and why you were there, explain what went wrong with the food and service, and state what action you expect the manager to take.",
      rubricCriteria: {
        title: "Email phàn nàn dịch vụ nhà hàng",
        category: "LETTER_EMAIL",
        expectedPoints: [
          "Event and date",
          "Food and service issues",
          "Requested action",
        ],
        taskAchievement:
          "Đầy đủ 3 nội dung: thời gian và mục đích bữa ăn, chi tiết sự cố món ăn/phục vụ, và yêu cầu bồi hoàn hoặc xin lỗi.",
        coherenceCohesion:
          "Văn phong lịch sự nhưng kiên quyết (Dear Manager, I am writing to express my disappointment...), kết thúc trang trọng (Yours sincerely).",
        lexicalResource:
          "Từ vựng phản ánh dịch vụ và phàn nàn (unacceptable, cold soup, delayed, compensation, apology).",
        grammarAccuracy:
          "Kết hợp thì quá khứ đơn, quá khứ tiếp diễn và câu điều kiện lịch sự (I would appreciate it if you could...).",
        targetGrammars: [
          "Thì quá khứ tiếp diễn kết hợp quá khứ đơn (While we were having dinner, ... happened)",
          "Cấu trúc yêu cầu lịch sự trang trọng (I would appreciate it if you could...)",
          "Thì hiện tại hoàn thành diễn tả trải nghiệm (We have never experienced...)",
        ],
        wordCount: { min: 100, max: 140 },
      },
      irtA: 1.3,
      irtB: 0.3,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b1-003",
      skillCode: "writing.story_experience",
      cefrLevel: CefrLevel.B1,
      type: ItemType.ESSAY,
      prompt:
        "Write a short story (100-130 words) about a memorable trip that did not go as planned: describe where you were going, explain what unexpected event happened, and share what you learned or felt afterward.",
      rubricCriteria: {
        title: "Kể lại chuyến đi đáng nhớ ngoài dự kiến",
        category: "STORY_DIARY",
        expectedPoints: [
          "Trip destination and plan",
          "Unexpected incident",
          "Lesson or reflection",
        ],
        taskAchievement:
          "Có đủ bối cảnh chuyến đi, tình huống bất ngờ và cảm nhận/bài học rút ra.",
        coherenceCohesion:
          "Dẫn chuyện mạch lạc với diễn biến rõ ràng từ đầu đến kết thúc.",
        lexicalResource:
          "Từ vựng tường thuật trải nghiệm, cảm xúc và chuyển biến tình huống bậc B1.",
        grammarAccuracy:
          "Phối hợp linh hoạt quá khứ đơn, quá khứ tiếp diễn và quá khứ hoàn thành.",
        targetGrammars: [
          "Kết hợp quá khứ đơn & quá khứ tiếp diễn (While we were driving...)",
          "Quá khứ hoàn thành cho sự việc xảy ra trước (had planned / had forgotten)",
          "Liên từ chỉ sự bất ngờ và kết quả (Suddenly, Fortunately, In the end)",
        ],
        wordCount: { min: 100, max: 130 },
      },
      irtA: 1.25,
      irtB: 0.25,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b1-004",
      skillCode: "writing.review_article",
      cefrLevel: CefrLevel.B1,
      type: ItemType.ESSAY,
      prompt:
        "Write a review (100-130 words) of a learning app or online course you have used recently: introduce its main purpose, discuss two strengths and one limitation, and explain whether you would recommend it to other learners.",
      rubricCriteria: {
        title: "Đánh giá ứng dụng hoặc khóa học hữu ích",
        category: "REVIEW_ARTICLE",
        expectedPoints: [
          "App or course purpose",
          "Strengths and limitation",
          "Overall recommendation",
        ],
        taskAchievement:
          "Giới thiệu rõ sản phẩm học tập, nêu 2 điểm mạnh, 1 hạn chế và kết luận đề xuất.",
        coherenceCohesion:
          "Phân đoạn hợp lý giữa giới thiệu, phân tích ưu nhược điểm và đánh giá tổng quát.",
        lexicalResource:
          "Từ vựng đánh giá công cụ học tập và trải nghiệm người dùng bậc B1.",
        grammarAccuracy:
          "Sử dụng chuẩn thì hiện tại hoàn thành, mệnh đề quan hệ và liên từ tương phản.",
        targetGrammars: [
          "Thì hiện tại hoàn thành cho trải nghiệm kéo dài (I have used... for three months)",
          "Mệnh đề quan hệ cơ bản (which helps learners...)",
          "Liên từ đối lập (Although, However, On the other hand)",
        ],
        wordCount: { min: 100, max: 130 },
      },
      irtA: 1.25,
      irtB: 0.35,
      irtC: 0.0,
    },

    // B2 (5 đề, 150–240 từ)
    {
      externalId: "cefr-write-b2-001",
      skillCode: "writing.opinion_essay",
      cefrLevel: CefrLevel.B2,
      type: ItemType.ESSAY,
      prompt:
        "Some people argue that working from home brings more benefits for employees, while others believe that working in an office fosters better collaboration. Write an essay (180-220 words) discussing both views and give your own opinion.",
      rubricCriteria: {
        title: "Làm việc từ xa hay tại văn phòng?",
        category: "ESSAY",
        expectedPoints: [
          "Benefits of WFH",
          "Benefits of Office",
          "Personal stance",
        ],
        taskAchievement:
          "Thảo luận rõ cả hai quan điểm (lợi ích làm việc từ xa vs làm việc tại văn phòng) và khẳng định lập trường cá nhân.",
        coherenceCohesion:
          "Bố cục 4 đoạn rõ ràng (Mở bài, Thân bài 1, Thân bài 2, Kết luận), dùng từ nối học thuật (Furthermore, On the other hand, Consequently).",
        lexicalResource:
          "Dùng từ vựng phong phú về công việc và năng suất: flexibility, commute, synergy, isolation, productivity.",
        grammarAccuracy:
          "Cấu trúc câu phức, câu điều kiện, mệnh đề quan hệ chuẩn xác, ít lỗi chính tả.",
        targetGrammars: [
          "Mệnh đề nhượng bộ & tương phản (While, Whereas, On the other hand)",
          "Thể bị động khách quan (It is argued that... / can be observed)",
          "Mệnh đề quan hệ xác định và không xác định (which, who)",
        ],
        wordCount: { min: 180, max: 220 },
      },
      irtA: 1.4,
      irtB: 1.0,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b2-002",
      skillCode: "writing.opinion_essay",
      cefrLevel: CefrLevel.B2,
      type: ItemType.ESSAY,
      prompt:
        "Some people believe that university education should be completely free for all students, while others think that students should pay tuition fees for higher education. Write an essay (180-220 words) discussing both views and give your own opinion.",
      rubricCriteria: {
        title: "Học phí đại học: Miễn phí hay tự đóng?",
        category: "ESSAY",
        expectedPoints: [
          "Arguments for free tuition",
          "Arguments for paying fees",
          "Balanced personal view",
        ],
        taskAchievement:
          "Phân tích cả hai mặt: lợi ích của việc miễn học phí đại học vs lý do cần thu học phí, và nêu rõ quan điểm cá nhân.",
        coherenceCohesion:
          "Bố cục bài luận học thuật chặt chẽ, luận điểm rõ ràng, sử dụng linh hoạt các liên từ (On the one hand, Conversely, In conclusion).",
        lexicalResource:
          "Vốn từ học thuật về giáo dục và kinh tế (tertiary education, financial burden, subsidy, equal opportunity, fiscal resources).",
        grammarAccuracy:
          "Sử dụng đa dạng câu bị động, câu phức, mệnh đề nhượng bộ (Although, Despite), cấu trúc đảo ngữ hoặc giả định.",
        targetGrammars: [
          "Cấu trúc nhượng bộ học thuật (Although, Despite the fact that)",
          "Thể bị động trong văn phong học thuật (Higher education should be subsidized)",
          "Câu điều kiện kết hợp (Mixed conditionals: If tuition were free...)",
        ],
        wordCount: { min: 180, max: 220 },
      },
      irtA: 1.5,
      irtB: 1.1,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b2-003",
      skillCode: "writing.opinion_essay",
      cefrLevel: CefrLevel.B2,
      type: ItemType.ESSAY,
      prompt:
        "The widespread use of smartphones and social media has negatively affected personal relationships and face-to-face communication. To what extent do you agree or disagree? Write an essay (180-220 words) supporting your position with relevant reasons and examples.",
      rubricCriteria: {
        title: "Ảnh hưởng của smartphone tới giao tiếp",
        category: "ESSAY",
        expectedPoints: [
          "Clear thesis/stance",
          "Impact on direct communication",
          "Constructive conclusion",
        ],
        taskAchievement:
          "Đưa ra lập trường rõ ràng và phát triển các luận cứ hỗ trợ logic bằng ví dụ cụ thể về tác động của smartphone đến các mối quan hệ.",
        coherenceCohesion:
          "Phân đoạn mạch lạc, chuyển tiếp ý mượt mà giữa các luận điểm (First and foremost, Moreover, In addition, To summarize).",
        lexicalResource:
          "Từ vựng phong phú về công nghệ và giao tiếp xã hội (digital distraction, superficial connections, interpersonal skills, alienation).",
        grammarAccuracy:
          "Kiểm soát tốt thì hiện tại hoàn thành, câu phức nhiều mệnh đề, mệnh đề quan hệ xác định và không xác định.",
        targetGrammars: [
          "Thì hiện tại hoàn thành & tiếp diễn (have transformed, have been decreasing)",
          "Mệnh đề quan hệ xác định và không xác định (which, who)",
          "Trạng từ liên kết luận điểm (First and foremost, Furthermore, Consequently)",
        ],
        wordCount: { min: 180, max: 220 },
      },
      irtA: 1.4,
      irtB: 1.2,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b2-004",
      skillCode: "writing.report_proposal",
      cefrLevel: CefrLevel.B2,
      type: ItemType.ESSAY,
      prompt:
        "Your university or workplace plans to renovate an unused courtyard. Write a proposal (160-200 words) to the management team: explain the current problem, suggest two practical green-space improvements, and describe how these changes will benefit daily well-being and productivity.",
      rubricCriteria: {
        title: "Đề xuất không gian xanh trong khuôn viên",
        category: "REPORT_PROPOSAL",
        expectedPoints: [
          "Current courtyard problem",
          "Two practical proposals",
          "Expected benefits",
        ],
        taskAchievement:
          "Nêu hiện trạng, 2 giải pháp cải tạo khả thi và lợi ích cụ thể với sức khỏe/năng suất.",
        coherenceCohesion:
          "Trình bày rõ từng phần đề xuất theo phong cách trang trọng, chuyên nghiệp.",
        lexicalResource:
          "Từ vựng về quy hoạch khuôn viên, bền vững và phúc lợi tập thể bậc B2.",
        grammarAccuracy:
          "Sử dụng tốt cấu trúc đề xuất trang trọng và câu bị động.",
        targetGrammars: [
          "Cấu trúc đề xuất trang trọng (It is recommended that... / I propose creating...)",
          "Thể bị động trong văn bản đề xuất (could be transformed into...)",
          "Liên từ tổ chức mục báo cáo (Firstly, In addition, As a result)",
        ],
        wordCount: { min: 160, max: 200 },
      },
      irtA: 1.4,
      irtB: 1.15,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-b2-005",
      skillCode: "writing.review_article",
      cefrLevel: CefrLevel.B2,
      type: ItemType.ESSAY,
      prompt:
        "Write a lifestyle blog article (160-200 words) about practicing digital minimalism: hook your readers with a relatable daily habit, share two realistic strategies to reduce screen clutter, and conclude with the positive impact on focus and mental clarity.",
      rubricCriteria: {
        title: "Bài blog về lối sống tối giản số",
        category: "REVIEW_ARTICLE",
        expectedPoints: [
          "Relatable opening hook",
          "Two realistic strategies",
          "Impact on focus and clarity",
        ],
        taskAchievement:
          "Mở bài thu hút, chia sẻ 2 chiến lược thực tế và kết luận rõ tác động tích cực.",
        coherenceCohesion:
          "Giọng văn bài blog gần gũi, dẫn dắt cuốn hút nhưng vẫn rõ cấu trúc đoạn.",
        lexicalResource:
          "Từ vựng phong phú về thói quen số, sự tập trung và cân bằng tinh thần bậc B2.",
        grammarAccuracy:
          "Dùng linh hoạt câu hỏi tu từ, mệnh đề phân từ và cấu trúc đảo nhấn mạnh.",
        targetGrammars: [
          "Câu hỏi tu từ thu hút người đọc (Have you ever unlocked your phone...?)",
          "Mệnh đề phân từ rút gọn (By turning off..., you can...)",
          "Cấu trúc nhấn mạnh lợi ích (Not only does it..., but it also...)",
        ],
        wordCount: { min: 160, max: 200 },
      },
      irtA: 1.35,
      irtB: 1.05,
      irtC: 0.0,
    },

    // C1 (3 đề, 220–270 từ)
    {
      externalId: "cefr-write-c1-001",
      skillCode: "writing.cause_solution",
      cefrLevel: CefrLevel.C1,
      type: ItemType.ESSAY,
      prompt:
        "Rapid urbanization in developing megacities has led to severe traffic congestion and deteriorating air quality. Write an essay (220-260 words) analyzing the primary causes of this trend and proposing viable long-term solutions for sustainable urban mobility.",
      rubricCriteria: {
        title: "Đô thị hóa nhanh và giao thông bền vững",
        category: "ESSAY",
        expectedPoints: [
          "Root causes of congestion",
          "Viable policy & infrastructure solutions",
          "Cohesive long-term outlook",
        ],
        taskAchievement:
          "Phân tích sâu nguyên nhân cốt lõi và đề xuất giải pháp hạ tầng/chính sách dài hạn khả thi.",
        coherenceCohesion:
          "Lập luận chặt chẽ, mạch liên kết tự nhiên ở cấp độ đoạn văn học thuật bậc C1.",
        lexicalResource:
          "Từ vựng chính sách đô thị và môi trường chuẩn xác, sắc thái cao (gridlock, mass transit, congestion pricing, stewardship).",
        grammarAccuracy:
          "Sử dụng thành thạo đảo ngữ, mệnh đề phân từ và danh từ hóa học thuật.",
        targetGrammars: [
          "Cấu trúc đảo ngữ nhấn mạnh (Not only has rapid migration..., but...)",
          "Mệnh đề phân từ nguyên nhân – kết quả (Driven by..., Leading to...)",
          "Danh từ hóa học thuật (Nominalization: expansion, reliance, implementation)",
        ],
        wordCount: { min: 220, max: 260 },
      },
      irtA: 1.55,
      irtB: 1.8,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-c1-002",
      skillCode: "writing.report_proposal",
      cefrLevel: CefrLevel.C1,
      type: ItemType.ESSAY,
      prompt:
        "Your company recently completed a three-month trial of a four-day workweek. Write a formal report (220-260 words) to senior leadership evaluating the trial's impact on productivity and employee well-being, identifying operational risks, and recommending next steps.",
      rubricCriteria: {
        title: "Báo cáo thử nghiệm làm việc 4 ngày/tuần",
        category: "REPORT_PROPOSAL",
        expectedPoints: [
          "Productivity & well-being findings",
          "Operational challenges observed",
          "Evidence-based recommendation",
        ],
        taskAchievement:
          "Đánh giá cân bằng kết quả năng suất/phúc lợi, rủi ro vận hành và khuyến nghị bước tiếp theo.",
        coherenceCohesion:
          "Cấu trúc báo cáo quản trị chuẩn mực, ngắn gọn và giàu lập luận thực tiễn.",
        lexicalResource:
          "Ngôn ngữ quản trị doanh nghiệp bậc C1 (deliverables, burnout, bottlenecks, asynchronous protocols).",
        grammarAccuracy:
          "Kiểm soát chuẩn bị động khách quan, mệnh đề nhượng bộ nâng cao và thức giả định.",
        targetGrammars: [
          "Ngôn ngữ báo cáo khách quan & bị động (It was observed that / Findings indicate)",
          "Mệnh đề nhượng bộ nâng cao (Notwithstanding / Albeit / Whereas)",
          "Cấu trúc khuyến nghị giả định (It is advisable that the board adopt...)",
        ],
        wordCount: { min: 220, max: 260 },
      },
      irtA: 1.55,
      irtB: 1.9,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-c1-003",
      skillCode: "writing.opinion_essay",
      cefrLevel: CefrLevel.C1,
      type: ItemType.ESSAY,
      prompt:
        "Generative artificial intelligence is reshaping university assignments and academic research. Some educators fear it undermines critical thinking, while others view it as an indispensable learning partner. Write an essay (230-270 words) evaluating both perspectives and defending your position.",
      rubricCriteria: {
        title: "Trí tuệ nhân tạo trong giáo dục đại học",
        category: "ESSAY",
        expectedPoints: [
          "Risks to academic rigor",
          "Pedagogical opportunities of AI",
          "Nuanced personal thesis",
        ],
        taskAchievement:
          "Đánh giá toàn diện hai quan điểm về AI trong đại học và bảo vệ luận điểm có chiều sâu.",
        coherenceCohesion:
          "Triển khai lập luận đa tầng, phản biện sắc sảo, kết luận nhất quán.",
        lexicalResource:
          "Từ vựng học thuật tinh tế về sư phạm và công nghệ (proliferation, conceptual mastery, pedagogical framework, ethical literacy).",
        grammarAccuracy:
          "Sử dụng đa dạng câu chẻ, động từ khuyết thiếu sắc thái và cấu trúc điều kiện phức.",
        targetGrammars: [
          "Câu chẻ & nhấn mạnh học thuật (What determines the outcome is...)",
          "Động từ khuyết thiếu hàm ý sắc thái (may erode, ought to redesign)",
          "Liên kết lập luận đa tầng (Conversely, Provided that, Ultimately)",
        ],
        wordCount: { min: 230, max: 270 },
      },
      irtA: 1.6,
      irtB: 2.0,
      irtC: 0.0,
    },

    // C2 (2 đề, 260–320 từ)
    {
      externalId: "cefr-write-c2-001",
      skillCode: "writing.cause_solution",
      cefrLevel: CefrLevel.C2,
      type: ItemType.ESSAY,
      prompt:
        "As global media platforms and transnational commerce accelerate cultural convergence, many fear that local languages and heritage traditions are being homogenized. Write an essay (260-320 words) examining the tensions between globalization and cultural identity, and argue how societies can foster dynamic preservation without sliding into insularity.",
      rubricCriteria: {
        title: "Bảo tồn bản sắc văn hóa trong toàn cầu hóa",
        category: "ESSAY",
        expectedPoints: [
          "Mechanics of cultural homogenization",
          "Critique of rigid insularity",
          "Vision for adaptive cultural stewardship",
        ],
        taskAchievement:
          "Phân tích sắc bén cơ chế đồng hóa văn hóa, phản biện chủ nghĩa khép kín và đề xuất hướng bảo tồn năng động.",
        coherenceCohesion:
          "Diễn ngôn mượt mà tự nhiên ở mức tinh thông, liên kết ý ẩn tinh tế và thuyết phục.",
        lexicalResource:
          "Vốn từ vựng văn hóa – xã hội bậc C2 chính xác, giàu biểu cảm (monoculture, structural asymmetry, insularity, vernacular, stewardship).",
        grammarAccuracy:
          "Làm chủ hoàn toàn đảo ngữ điều kiện, mệnh đề quan hệ nâng cao và ngôn ngữ học thuật thận trọng.",
        targetGrammars: [
          "Đảo ngữ điều kiện & nhượng bộ nâng cao (Were societies to..., Tempting though it may be...)",
          "Mệnh đề quan hệ không xác định nâng cao (whereby, in which, by which)",
          "Sắc thái học thuật & ngôn ngữ thận trọng (hedging: arguably, far from being)",
        ],
        wordCount: { min: 260, max: 320 },
      },
      irtA: 1.7,
      irtB: 2.4,
      irtC: 0.0,
    },
    {
      externalId: "cefr-write-c2-002",
      skillCode: "writing.report_proposal",
      cefrLevel: CefrLevel.C2,
      type: ItemType.ESSAY,
      prompt:
        "A metropolitan council is deploying ubiquitous sensors and predictive analytics to optimize energy, policing, and transit. Write a policy proposal (260-320 words) critiquing the ethical and civic risks of unchecked urban surveillance and outlining an enforceable governance framework that safeguards citizen autonomy.",
      rubricCriteria: {
        title: "Kiến nghị đạo đức dữ liệu cho đô thị thông minh",
        category: "REPORT_PROPOSAL",
        expectedPoints: [
          "Ethical & civic surveillance risks",
          "Enforceable governance mechanisms",
          "Balance of efficiency and civic trust",
        ],
        taskAchievement:
          "Phản biện sâu rủi ro đạo đức/quyền công dân và thiết kế khung quản trị có tính thực thi pháp lý rõ ràng.",
        coherenceCohesion:
          "Văn bản kiến nghị chính sách sắc sảo, cấu trúc logic chặt chẽ và thuyết phục cao.",
        lexicalResource:
          "Thuật ngữ quản trị dữ liệu & đạo đức công nghệ bậc C2 (telemetry, algorithmic opacity, data minimization, sunset clauses, legitimacy).",
        grammarAccuracy:
          "Sử dụng chính xác bàng thái cách, cấu trúc song song tu từ và liên kết diễn ngôn phức hợp.",
        targetGrammars: [
          "Bàng thái cách & cấu trúc chính sách (It is imperative that the council mandate...)",
          "Cấu trúc song song & nhấn mạnh tu từ (Not merely..., but fundamentally...)",
          "Liên kết diễn ngôn chặt chẽ ở cấp độ đoạn (To that end, Absent such safeguards)",
        ],
        wordCount: { min: 260, max: 320 },
      },
      irtA: 1.7,
      irtB: 2.5,
      irtC: 0.0,
    },
  ];

  // ==========================================
  // 4. SPEAKING: Standalone Prompts - Level B1 & C1
  // ==========================================
  const speakingItems = [
    {
      externalId: "cefr-speak-b1-001",
      skillCode: "speaking.solution_presentation",
      cefrLevel: CefrLevel.B1,
      type: ItemType.SPEAKING_PROMPT,
      prompt:
        "Situation: Your university is planning to improve student wellness. You have 3 options: building a new outdoor gym, providing free counseling services, or organizing weekly yoga classes. Which option do you think is best? Explain your reasons in 1.5 - 2 minutes.",
      rubricCriteria: {
        timeLimitSeconds: 120,
        preparationTimeSeconds: 60,
        minSpeakingSeconds: 90,
        maxSpeakingSeconds: 120,
        fluencyCoherence:
          "Nói liên tục trong 1.5 - 2 phút, ít ngập ngừng, có ý so sánh ưu nhược điểm của các lựa chọn.",
        pronunciation:
          "Phát âm rõ ràng, trọng âm từ và ngữ điệu câu cơ bản đúng.",
        lexicalResource:
          "Sử dụng từ vựng liên quan đến sức khỏe thể chất và tinh thần: mental health, fitness, stress relief, community.",
        grammarRange:
          "Sử dụng câu điều kiện loại 1/2 và các cấu trúc nêu quan điểm: In my opinion, I prefer... because...",
      },
      irtA: 1.1,
      irtB: 0.1,
      irtC: 0.0,
    },
    {
      externalId: "cefr-speak-c1-001",
      skillCode: "speaking.topic_argument",
      cefrLevel: CefrLevel.C1,
      type: ItemType.SPEAKING_PROMPT,
      prompt:
        'Topic: "Artificial intelligence in education will eventually make human teachers obsolete." Do you agree or disagree with this statement? Deliver a coherent argument (2 - 3 minutes) addressing educational ethics, empathy, and technological capability.',
      rubricCriteria: {
        timeLimitSeconds: 180,
        preparationTimeSeconds: 60,
        minSpeakingSeconds: 120,
        maxSpeakingSeconds: 180,
        fluencyCoherence:
          "Trình bày trôi chảy tự nhiên, lập luận sắc bén có chiều sâu và liên kết chặt chẽ.",
        pronunciation:
          "Ngữ điệu tự nhiên, nhấn nhá cảm xúc và nhịp điệu bản ngữ.",
        lexicalResource:
          "Từ vựng học thuật cao cấp: pedagogical nuance, emotional intelligence, personalized tutoring, ethical oversight.",
        grammarRange:
          "Biến hóa linh hoạt các cấu trúc ngữ pháp phức tạp, đảo ngữ, bị động kép.",
      },
      irtA: 1.5,
      irtB: 1.9,
      irtC: 0.0,
    },
  ];

  // Gom tất cả các câu hỏi vào transaction để thực thi atomic & tối ưu hiệu năng
  const itemOperations: Array<Prisma.PrismaPromise<unknown>> = [];

  for (let i = 0; i < readingItemsB1.length; i++) {
    const item = readingItemsB1[i];
    const itemData = {
      groupId: readingGroupB1.id,
      itemOrder: i + 1,
      bankVersion: CEFR_SEED_VERSION,
      skill: AssessmentSkill.READING,
      skillCode: item.skillCode,
      cefrLevel: item.cefrLevel,
      type: item.type,
      prompt: item.prompt,
      options: item.options,
      correctOption: item.correctOption,
      explanation: item.explanation,
      irtA: item.irtA,
      irtB: item.irtB,
      irtC: item.irtC,
    };
    itemOperations.push(
      prisma.assessmentItem.upsert({
        where: { externalId: item.externalId },
        update: itemData,
        create: {
          externalId: item.externalId,
          ...itemData,
        },
      }),
    );
  }

  for (let i = 0; i < listeningItemsB2.length; i++) {
    const item = listeningItemsB2[i];
    const itemData = {
      groupId: listeningGroupB2.id,
      itemOrder: i + 1,
      bankVersion: CEFR_SEED_VERSION,
      skill: AssessmentSkill.LISTENING,
      skillCode: item.skillCode,
      cefrLevel: item.cefrLevel,
      type: item.type,
      prompt: item.prompt,
      options: item.options,
      correctOption: item.correctOption,
      explanation: item.explanation,
      irtA: item.irtA,
      irtB: item.irtB,
      irtC: item.irtC,
    };
    itemOperations.push(
      prisma.assessmentItem.upsert({
        where: { externalId: item.externalId },
        update: itemData,
        create: {
          externalId: item.externalId,
          ...itemData,
        },
      }),
    );
  }

  for (const item of STANDALONE_READING_MC_ITEMS) {
    const itemData = {
      groupId: null,
      bankVersion: CEFR_SEED_VERSION,
      skill: AssessmentSkill.READING,
      skillCode: item.skillCode,
      cefrLevel: item.cefrLevel,
      type: item.type,
      passage: item.passage,
      prompt: item.prompt,
      options: item.options,
      correctOption: item.correctOption,
      explanation: item.explanation,
      usageScope: ItemUsageScope.MOCK_EXAM,
      irtA: item.irtA,
      irtB: item.irtB,
      irtC: item.irtC,
    };
    itemOperations.push(
      prisma.assessmentItem.upsert({
        where: { externalId: item.externalId },
        update: itemData,
        create: {
          externalId: item.externalId,
          ...itemData,
        },
      }),
    );
  }

  for (const item of writingItems) {
    const itemData = {
      bankVersion: CEFR_SEED_VERSION,
      skill: AssessmentSkill.WRITING,
      skillCode: item.skillCode,
      cefrLevel: item.cefrLevel,
      type: item.type,
      prompt: item.prompt,
      rubricCriteria: item.rubricCriteria,
      usageScope: ItemUsageScope.ALL,
      irtA: item.irtA,
      irtB: item.irtB,
      irtC: item.irtC,
    };
    itemOperations.push(
      prisma.assessmentItem.upsert({
        where: { externalId: item.externalId },
        update: itemData,
        create: {
          externalId: item.externalId,
          ...itemData,
        },
      }),
    );
  }

  for (const item of speakingItems) {
    const itemData = {
      bankVersion: CEFR_SEED_VERSION,
      skill: AssessmentSkill.SPEAKING,
      skillCode: item.skillCode,
      cefrLevel: item.cefrLevel,
      type: item.type,
      prompt: item.prompt,
      rubricCriteria: item.rubricCriteria,
      usageScope: ItemUsageScope.ALL,
      irtA: item.irtA,
      irtB: item.irtB,
      irtC: item.irtC,
    };
    itemOperations.push(
      prisma.assessmentItem.upsert({
        where: { externalId: item.externalId },
        update: itemData,
        create: {
          externalId: item.externalId,
          ...itemData,
        },
      }),
    );
  }

  await prisma.$transaction(itemOperations);
  const itemsCount = itemOperations.length;

  return { groupsCount, itemsCount };
}

async function main(): Promise<void> {
  const databaseUrl = process.env.DATABASE_URL;
  if (!databaseUrl) {
    throw new Error("Set DATABASE_URL to the target database.");
  }
  const databaseName = new URL(databaseUrl).pathname.slice(1);
  if (!/^(lingoroad(_(demo|test))?|postgres)$/.test(databaseName)) {
    throw new Error(
      "Seed CLI only accepts databases named lingoroad, lingoroad_demo, lingoroad_test or postgres.",
    );
  }

  const prisma = new PrismaClient();
  try {
    const result = await seedCefrBank(prisma);
    console.log(
      `Seeded CEFR Bank (${CEFR_SEED_VERSION}): ${result.groupsCount} groups, ${result.itemsCount} items.`,
    );
  } finally {
    await prisma.$disconnect();
  }
}

if (require.main === module) {
  main().catch((error: unknown) => {
    console.error(error instanceof Error ? error.message : "CEFR seed failed.");
    process.exitCode = 1;
  });
}
