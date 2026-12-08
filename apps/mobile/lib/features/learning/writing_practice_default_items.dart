part of 'writing_evaluation_service.dart';

const List<WritingPracticeItem> _defaultWritingPracticeItems = [
    // ==========================================
    // A1 (4 đề, 25–45 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-a1-001',
      externalId: 'cefr-write-a1-001',
      skillCode: 'writing.personal_note',
      category: WritingPracticeItem.categoryStoryDiary,
      cefrLevel: 'A1',
      title: 'Giới thiệu bản thân với câu lạc bộ',
      prompt:
          'You just joined an English club. Write a short note (25-40 words) to introduce yourself: say your name and hometown, your job or study, and one hobby you enjoy.',
      rubricCriteria: {
        'promptVocabulary': [
          {'word': 'club', 'meaning': 'câu lạc bộ', 'partOfSpeech': 'Danh từ'},
          {
            'word': 'English club',
            'meaning': 'câu lạc bộ tiếng Anh',
            'partOfSpeech': 'Cụm danh từ',
          },
        ],
        'minWords': 25,
        'maxWords': 40,
        'expectedPoints': [
          'Name and hometown',
          'Job or study',
          'Favorite hobby',
        ],
        'targetGrammars': [
          'Động từ to be ở hiện tại đơn (I am, My name is)',
          'Thì hiện tại đơn tả sở thích (I like / I love + V-ing)',
          'Liên từ đơn giản (and, also)',
        ],
      },
      sampleText:
          'Hi everyone! My name is Linh and I am from Da Nang. I am a university student studying marketing. In my free time, I love listening to music and cooking with my sister. Nice to meet you all!',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a1-002',
      externalId: 'cefr-write-a1-002',
      skillCode: 'writing.message_postcard',
      category: WritingPracticeItem.categoryMessageNote,
      cefrLevel: 'A1',
      title: 'Tin nhắn rủ bạn đi uống cà phê',
      prompt:
          'Write a short message (25-40 words) to your friend Anna to invite her for coffee this Sunday: suggest the time, name the cafe, and ask if she can come.',
      rubricCriteria: {
        'minWords': 25,
        'maxWords': 40,
        'expectedPoints': [
          'Suggested time',
          'Cafe location',
          'Invitation question',
        ],
        'targetGrammars': [
          'Câu rủ rê đơn giản (Let\'s meet / Would you like to...?)',
          'Giới từ chỉ thời gian & địa điểm (on Sunday, at 9 a.m., at...)',
          'Câu hỏi có/không với động từ khuyết thiếu (Can you come?)',
        ],
      },
      sampleText:
          'Hi Anna! Are you free this Sunday morning? Let\'s meet at 9 a.m. at Green Bean Cafe near the park. They have great iced coffee and cakes. Can you come with me? Text me soon!',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a1-003',
      externalId: 'cefr-write-a1-003',
      skillCode: 'writing.message_postcard',
      category: WritingPracticeItem.categoryMessageNote,
      cefrLevel: 'A1',
      title: 'Bưu thiếp kể về kỳ nghỉ biển',
      prompt:
          'You are on a beach holiday with your family. Write a short postcard (30-45 words) to your friend: say where you are, describe the weather, and mention one activity you do every day.',
      rubricCriteria: {
        'minWords': 30,
        'maxWords': 45,
        'expectedPoints': [
          'Holiday place',
          'Weather description',
          'Daily beach activity',
        ],
        'targetGrammars': [
          'Thì hiện tại tiếp diễn (We are staying / I am having fun)',
          'Tính từ miêu tả thời tiết (sunny, warm, blue)',
          'Thì hiện tại đơn với trạng từ tần suất (every morning)',
        ],
      },
      sampleText:
          'Dear Tom, I am on holiday in Nha Trang with my family. The weather is warm and sunny every day. In the morning, we swim in the clear blue sea and eat fresh seafood. Wish you were here! Best, Nam.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a1-004',
      externalId: 'cefr-write-a1-004',
      skillCode: 'writing.personal_note',
      category: WritingPracticeItem.categoryStoryDiary,
      cefrLevel: 'A1',
      title: 'Một ngày thường nhật của tôi',
      prompt:
          'Write a short diary entry (30-45 words) about your typical weekday: say what time you wake up, what you do in the morning and afternoon, and how you relax in the evening.',
      rubricCriteria: {
        'minWords': 30,
        'maxWords': 45,
        'expectedPoints': [
          'Wake-up time',
          'Daytime routine',
          'Evening relaxation',
        ],
        'targetGrammars': [
          'Thì hiện tại đơn tả thói quen (I wake up, I go to work)',
          'Trạng từ chỉ tần suất (usually, often, always)',
          'Từ nối trình tự thời gian (First, Then, After dinner)',
        ],
      },
      sampleText:
          'I usually wake up at 6:30 a.m. and have breakfast with my family. I study at school in the morning and do homework in the afternoon. In the evening, I watch short English videos and read a book before bed.',
    ),

    // ==========================================
    // A2 (4 đề, 45–80 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-a2-001',
      externalId: 'cefr-write-a2-001',
      skillCode: 'writing.transactional_letter',
      category: WritingPracticeItem.categoryLetterEmail,
      cefrLevel: 'A2',
      title: 'Email hỏi tìm áo khoác bỏ quên',
      prompt:
          'You recently stayed at a hotel in Hanoi and left your jacket in the room. Write an email (60-80 words) to the hotel receptionist. In your email: say who you are and when you stayed, describe your jacket, and ask how you can get it back.',
      rubricCriteria: {
        'minWords': 60,
        'maxWords': 80,
        'expectedPoints': ['Identity', 'Jacket description', 'Retrieval method'],
        'targetGrammars': [
          'Thì quá khứ đơn (Past Simple: stayed, forgot)',
          'Câu hỏi đề nghị lịch sự (Can you / Could you)',
          'Liên từ nối cơ bản (and, but, because)',
        ],
      },
      sampleText:
          'Dear Hotel Receptionist, My name is Nam and I stayed in room 302 at your hotel last weekend from Friday to Sunday. Unfortunately, I left my dark blue cotton jacket with two white pockets inside the closet. Could you please check with housekeeping to see if they found it and tell me how I can arrange to pick it up or have it delivered? Thank you very much for your help. Best regards, Nam.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a2-002',
      externalId: 'cefr-write-a2-002',
      skillCode: 'writing.transactional_letter',
      category: WritingPracticeItem.categoryLetterEmail,
      cefrLevel: 'A2',
      title: 'Email xin nghỉ lớp tiếng Anh',
      prompt:
          'You cannot go to an English class tomorrow evening. Write an email (50-70 words) to your English teacher, Mr. David. In your email: explain why you cannot attend the class, ask what homework you need to prepare, and state when you will hand in the assignment.',
      rubricCriteria: {
        'minWords': 50,
        'maxWords': 70,
        'expectedPoints': [
          'Reason for absence',
          'Ask for homework',
          'Submission promise',
        ],
        'targetGrammars': [
          'Thì tương lai đơn & khuyết thiếu (will, cannot)',
          'Câu hỏi lịch sự trang trọng (Could you please...?)',
          'Liên từ chỉ nguyên nhân kết quả (because, so)',
        ],
      },
      sampleText:
          'Dear Mr. David, I am writing to let you know that I cannot attend our English class tomorrow evening because I have a high fever and need to rest at home. Could you please tell me what homework I need to prepare for the next lesson? I will hand in my assignment this Friday afternoon. Thank you very much for your understanding. Sincerely, Minh.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a2-003',
      externalId: 'cefr-write-a2-003',
      skillCode: 'writing.message_postcard',
      category: WritingPracticeItem.categoryMessageNote,
      cefrLevel: 'A2',
      title: 'Lời nhắn nhờ hàng xóm nhận hộ bưu phẩm',
      prompt:
          'A delivery will arrive at your apartment while you are at work tomorrow afternoon. Write a note (45-65 words) to your neighbor, Mrs. Lan: explain why you are away, ask if she can receive the parcel, and say when you will pick it up.',
      rubricCriteria: {
        'minWords': 45,
        'maxWords': 65,
        'expectedPoints': [
          'Reason for being away',
          'Polite request for parcel',
          'Pick-up time',
        ],
        'targetGrammars': [
          'Câu yêu cầu lịch sự (Could you please / Would you mind)',
          'Mệnh đề thời gian với while / when',
          'Thì tương lai với will / be going to',
        ],
      },
      sampleText:
          'Dear Mrs. Lan, I have a meeting at the office tomorrow afternoon, so I will not be home when my book parcel arrives around 3 p.m. Could you please receive it for me at your door? I will come by at 6:30 p.m. to pick it up and bring you some fruit. Thank you so much for your kindness! Best, Hoa.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-a2-004',
      externalId: 'cefr-write-a2-004',
      skillCode: 'writing.review_article',
      category: WritingPracticeItem.categoryReviewArticle,
      cefrLevel: 'A2',
      title: 'Đánh giá quán ăn yêu thích gần nhà',
      prompt:
          'Write a short review (55-75 words) of your favorite local restaurant for a food website: say where it is and what food it serves, explain why you like the atmosphere or service, and state who you recommend it to.',
      rubricCriteria: {
        'minWords': 55,
        'maxWords': 75,
        'expectedPoints': [
          'Location and dishes',
          'Atmosphere and service',
          'Recommendation',
        ],
        'targetGrammars': [
          'Cấu trúc miêu tả với there is / there are',
          'So sánh hơn cơ bản (fresher, cheaper than)',
          'Cụm từ đưa ra gợi ý (I recommend it to...)',
        ],
      },
      sampleText:
          'Pho Co Kitchen is my favorite restaurant on Tran Phu Street. It serves traditional Vietnamese noodles and crispy spring rolls at very reasonable prices. The dining room is clean and cozy, and the waiters are always smiling and faster than other places nearby. Everything tastes fresh and homemade. I strongly recommend this spot to families and students looking for a warm, delicious dinner.',
    ),

    // ==========================================
    // B1 (4 đề, 80–140 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-b1-001',
      externalId: 'cefr-write-b1-001',
      skillCode: 'writing.transactional_letter',
      category: WritingPracticeItem.categoryLetterEmail,
      cefrLevel: 'B1',
      title: 'Email gợi ý du lịch quê hương cho bạn',
      prompt:
          'An English-speaking friend named Alex is planning to visit your hometown next month and has asked for your advice. Write an email (80-120 words) to Alex. In your email: suggest the best time to visit and why, recommend at least two interesting places to see, and advise on what local food to try.',
      rubricCriteria: {
        'minWords': 80,
        'maxWords': 120,
        'expectedPoints': [
          'Best time to visit',
          'Two local attractions',
          'Recommended food',
        ],
        'targetGrammars': [
          'Mẫu câu gợi ý & khuyên nhủ (You should, Why don\'t you, I recommend)',
          'Câu điều kiện loại 1 (If you visit..., you will see...)',
          'Trạng từ chỉ thứ tự và bổ sung (First, Besides, In addition)',
        ],
      },
      sampleText:
          'Hi Alex, I am so thrilled to hear that you are planning to visit Hanoi next month! Early autumn is definitely the best time to come because the weather is pleasantly cool and sunny for walking. If you stay near the center, you should definitely explore the Old Quarter and walk around Hoan Kiem Lake in the evening. Besides sightseeing, I recommend trying Pho and Bun Cha at traditional street stalls because the flavors are unforgettable. Let me know your flight dates so we can meet up! Warm regards, Nam.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b1-002',
      externalId: 'cefr-write-b1-002',
      skillCode: 'writing.transactional_letter',
      category: WritingPracticeItem.categoryLetterEmail,
      cefrLevel: 'B1',
      title: 'Email phàn nàn dịch vụ nhà hàng',
      prompt:
          'You recently had a birthday dinner with your friends at a local restaurant, but you were very dissatisfied with the service and the food. Write a formal email (100-140 words) to the restaurant manager. In your email: state when and why you were there, explain what went wrong with the food and service, and state what action you expect the manager to take.',
      rubricCriteria: {
        'minWords': 100,
        'maxWords': 140,
        'expectedPoints': [
          'Event and date',
          'Food and service issues',
          'Requested action',
        ],
        'targetGrammars': [
          'Thì quá khứ tiếp diễn kết hợp quá khứ đơn (While we were having dinner, ... happened)',
          'Cấu trúc yêu cầu lịch sự trang trọng (I would appreciate it if you could...)',
          'Thì hiện tại hoàn thành diễn tả trải nghiệm (We have never experienced...)',
        ],
      },
      sampleText:
          'Dear Restaurant Manager, I am writing to express my disappointment regarding our dinner at your restaurant on November 5th for my birthday celebration. Although we had booked a table in advance, we had to wait forty minutes to be seated. While we were waiting for our main courses, the waitstaff seemed very inattentive, and when the dishes finally arrived, the soup was completely cold. We have never experienced such poor service at your restaurant before. Because this ruined a special occasion, I would appreciate it if you could offer an official apology and a partial refund for our meal. I look forward to your prompt reply. Yours sincerely, Minh Nguyen.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b1-003',
      externalId: 'cefr-write-b1-003',
      skillCode: 'writing.story_experience',
      category: WritingPracticeItem.categoryStoryDiary,
      cefrLevel: 'B1',
      title: 'Kể lại chuyến đi đáng nhớ ngoài dự kiến',
      prompt:
          'Write a short story (100-130 words) about a memorable trip that did not go as planned: describe where you were going, explain what unexpected event happened, and share what you learned or felt afterward.',
      rubricCriteria: {
        'minWords': 100,
        'maxWords': 130,
        'expectedPoints': [
          'Trip destination and plan',
          'Unexpected incident',
          'Lesson or reflection',
        ],
        'targetGrammars': [
          'Kết hợp quá khứ đơn & quá khứ tiếp diễn (While we were driving...)',
          'Quá khứ hoàn thành cho sự việc xảy ra trước (had planned / had forgotten)',
          'Liên từ chỉ sự bất ngờ và kết quả (Suddenly, Fortunately, In the end)',
        ],
      },
      sampleText:
          'Last summer, my friends and I planned a relaxing weekend trip to Da Lat. We had booked a hillside homestay weeks earlier and packed light clothes. However, while we were riding up the mountain pass, a sudden heavy storm forced our bus to stop at a small roadside town for three hours. At first, everyone felt disappointed because our schedule was ruined. Fortunately, a local family invited us into their warm cafe and taught us how to roast coffee beans while we waited for the rain to stop. In the end, that unplanned stop became the highlight of the whole journey and taught me to stay flexible whenever plans change.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b1-004',
      externalId: 'cefr-write-b1-004',
      skillCode: 'writing.review_article',
      category: WritingPracticeItem.categoryReviewArticle,
      cefrLevel: 'B1',
      title: 'Đánh giá ứng dụng hoặc khóa học hữu ích',
      prompt:
          'Write a review (100-130 words) of a learning app or online course you have used recently: introduce its main purpose, discuss two strengths and one limitation, and explain whether you would recommend it to other learners.',
      rubricCriteria: {
        'minWords': 100,
        'maxWords': 130,
        'expectedPoints': [
          'App or course purpose',
          'Strengths and limitation',
          'Overall recommendation',
        ],
        'targetGrammars': [
          'Thì hiện tại hoàn thành cho trải nghiệm kéo dài (I have used... for three months)',
          'Mệnh đề quan hệ cơ bản (which helps learners...)',
          'Liên từ đối lập (Although, However, On the other hand)',
        ],
      },
      sampleText:
          'I have used a daily English podcast course for three months to improve my listening skills for work. The course provides short five-minute lessons which focus on real workplace conversations and practical idioms. Its biggest strengths are the clear transcripts and quick review quizzes that help me remember new expressions effortlessly. However, one limitation is that the app does not offer live speaking feedback from teachers, so shy learners still need another way to practice pronunciation. Although it cannot replace a full classroom, I would definitely recommend this course to busy students and professionals who want a flexible habit during their daily commute.',
    ),

    // ==========================================
    // B2 (5 đề, 150–240 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-b2-001',
      externalId: 'cefr-write-b2-001',
      skillCode: 'writing.opinion_essay',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'B2',
      title: 'Làm việc từ xa hay tại văn phòng?',
      prompt:
          'Some people argue that working from home brings more benefits for employees, while others believe that working in an office fosters better collaboration. Write an essay (180-220 words) discussing both views and give your own opinion.',
      rubricCriteria: {
        'minWords': 180,
        'maxWords': 220,
        'expectedPoints': [
          'Benefits of WFH',
          'Benefits of Office',
          'Personal stance',
        ],
        'targetGrammars': [
          'Mệnh đề nhượng bộ & tương phản (While, Whereas, On the other hand)',
          'Thể bị động khách quan (It is argued that... / can be observed)',
          'Mệnh đề quan hệ xác định và không xác định (which, who)',
        ],
      },
      sampleText:
          'In recent years, the debate between working remotely and working in a traditional office has gained widespread attention. On the one hand, it is argued that working from home provides employees with greater flexibility and eliminates stressful daily commutes. Workers who manage their own schedules often report higher focus on independent tasks and a healthier work-life balance. On the other hand, office environments foster spontaneous collaboration and stronger team cohesion, which are difficult to replicate through video calls alone. Complex problems can often be resolved more efficiently through brief face-to-face discussions, and junior staff tend to learn faster when mentored directly by experienced colleagues. Nevertheless, full-time remote arrangements may lead to social isolation, whereas rigid office policies reduce autonomy. In my opinion, while both approaches offer clear advantages, a hybrid model combining two or three collaborative office days with remote flexibility delivers the most sustainable balance for modern organizations and employees alike.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b2-002',
      externalId: 'cefr-write-b2-002',
      skillCode: 'writing.opinion_essay',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'B2',
      title: 'Học phí đại học: Miễn phí hay tự đóng?',
      prompt:
          'Some people believe that university education should be completely free for all students, while others think that students should pay tuition fees for higher education. Write an essay (180-220 words) discussing both views and give your own opinion.',
      rubricCriteria: {
        'minWords': 180,
        'maxWords': 220,
        'expectedPoints': [
          'Arguments for free tuition',
          'Arguments for paying fees',
          'Balanced personal view',
        ],
        'targetGrammars': [
          'Cấu trúc nhượng bộ học thuật (Although, Despite the fact that)',
          'Thể bị động trong văn phong học thuật (Higher education should be subsidized)',
          'Câu điều kiện kết hợp (Mixed conditionals: If tuition were free...)',
        ],
      },
      sampleText:
          'The question of whether higher education should be completely tuition-free has sparked intense public debate. Proponents of free university education assert that removing financial barriers guarantees equal opportunities for talented students regardless of their family income, thereby cultivating a highly skilled workforce for the nation. If tuition were fully subsidized, young graduates would also start their careers without crippling debt. Conversely, opponents argue that funding universal higher education places an enormous burden on national taxpayers and might reduce investment in teaching quality and research laboratories. Despite the fact that free access sounds ideal, charging moderate fees can encourage students to take their studies more seriously. In my opinion, although making university free for every student may strain public budgets, governments should combine need-based scholarships with income-contingent loans so that no capable learner is denied higher education due to financial constraints.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b2-003',
      externalId: 'cefr-write-b2-003',
      skillCode: 'writing.opinion_essay',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'B2',
      title: 'Ảnh hưởng của smartphone tới giao tiếp',
      prompt:
          'The widespread use of smartphones and social media has negatively affected personal relationships and face-to-face communication. To what extent do you agree or disagree? Write an essay (180-220 words) supporting your position with relevant reasons and examples.',
      rubricCriteria: {
        'minWords': 180,
        'maxWords': 220,
        'expectedPoints': [
          'Clear thesis/stance',
          'Impact on direct communication',
          'Constructive conclusion',
        ],
        'targetGrammars': [
          'Thì hiện tại hoàn thành & tiếp diễn (have transformed, have been decreasing)',
          'Mệnh đề quan hệ xác định và không xác định (which, who)',
          'Trạng từ liên kết luận điểm (First and foremost, Furthermore, Consequently)',
        ],
      },
      sampleText:
          'Over the past decade, smartphones and social media platforms have transformed how people interact every day. I largely agree that excessive reliance on these devices has negatively affected personal relationships and face-to-face communication. First and foremost, it has become commonplace during family dinners or social gatherings to see individuals checking notifications instead of listening attentively to those beside them. Consequently, meaningful conversations have been decreasing in depth and duration. Furthermore, text messages lack facial expressions and tone of voice, which are essential for building genuine empathy and avoiding misunderstandings. Admittedly, digital platforms help people who live abroad stay connected with relatives across time zones. However, virtual convenience should complement rather than replace physical presence. In conclusion, while smartphones offer undeniable practical value, individuals must set intentional screen-free boundaries during shared moments to preserve authentic human bonds.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b2-004',
      externalId: 'cefr-write-b2-004',
      skillCode: 'writing.report_proposal',
      category: WritingPracticeItem.categoryReportProposal,
      cefrLevel: 'B2',
      title: 'Đề xuất không gian xanh trong khuôn viên',
      prompt:
          'Your university or workplace plans to renovate an unused courtyard. Write a proposal (160-200 words) to the management team: explain the current problem, suggest two practical green-space improvements, and describe how these changes will benefit daily well-being and productivity.',
      rubricCriteria: {
        'minWords': 160,
        'maxWords': 200,
        'expectedPoints': [
          'Current courtyard problem',
          'Two practical proposals',
          'Expected benefits',
        ],
        'targetGrammars': [
          'Cấu trúc đề xuất trang trọng (It is recommended that... / I propose creating...)',
          'Thể bị động trong văn bản đề xuất (could be transformed into...)',
          'Liên từ tổ chức mục báo cáo (Firstly, In addition, As a result)',
        ],
      },
      sampleText:
          'Purpose: This proposal outlines practical ways to transform the unused central courtyard into a vibrant green space for students and staff. Current Situation: At present, the concrete courtyard lacks shade and seating, which leaves it empty during midday heat and provides no quiet outdoor area for short breaks. Proposed Improvements: Firstly, it is recommended that native shade trees and low-maintenance planter boxes be installed along the perimeter to lower ambient temperatures naturally. In addition, weather-resistant benches with solar-powered charging stations should be placed in small clusters so individuals can read, hold informal discussions, or recharge between sessions. Expected Benefits: Creating an accessible garden would significantly reduce mental fatigue and encourage healthier outdoor breaks. As a result, both concentration and overall community satisfaction are likely to improve at a modest maintenance cost. Implementing this renovation in two phases would ensure minimal disruption to daily schedules.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-b2-005',
      externalId: 'cefr-write-b2-005',
      skillCode: 'writing.review_article',
      category: WritingPracticeItem.categoryReviewArticle,
      cefrLevel: 'B2',
      title: 'Bài blog về lối sống tối giản số',
      prompt:
          'Write a lifestyle blog article (160-200 words) about practicing digital minimalism: hook your readers with a relatable daily habit, share two realistic strategies to reduce screen clutter, and conclude with the positive impact on focus and mental clarity.',
      rubricCriteria: {
        'minWords': 160,
        'maxWords': 200,
        'expectedPoints': [
          'Relatable opening hook',
          'Two realistic strategies',
          'Impact on focus and clarity',
        ],
        'targetGrammars': [
          'Câu hỏi tu từ thu hút người đọc (Have you ever unlocked your phone...?)',
          'Mệnh đề phân từ rút gọn (By turning off..., you can...)',
          'Cấu trúc nhấn mạnh lợi ích (Not only does it..., but it also...)',
        ],
      },
      sampleText:
          'Have you ever unlocked your phone just to check the time and realized twenty minutes later that you were still scrolling through endless feeds? That quiet habit drains far more mental energy than most of us notice. Digital minimalism is not about abandoning technology; it is about choosing tools intentionally. To start, try turning off all non-essential notifications so only real human messages can interrupt your day. By silencing constant badges and promotional alerts, you immediately regain control over your attention span. Second, create one screen-free routine each morning—such as enjoying breakfast or commuting with music instead of social media—and keep only your five most useful apps on the home screen. Not only does this reduce daily anxiety, but it also creates room for deeper reading, better sleep, and genuine conversations. Even a few small boundaries can turn your phone back into a helpful tool rather than a constant distraction.',
    ),

    // ==========================================
    // C1 (3 đề, 220–270 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-c1-001',
      externalId: 'cefr-write-c1-001',
      skillCode: 'writing.cause_solution',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'C1',
      title: 'Đô thị hóa nhanh và giao thông bền vững',
      prompt:
          'Rapid urbanization in developing megacities has led to severe traffic congestion and deteriorating air quality. Write an essay (220-260 words) analyzing the primary causes of this trend and proposing viable long-term solutions for sustainable urban mobility.',
      rubricCriteria: {
        'minWords': 220,
        'maxWords': 260,
        'expectedPoints': [
          'Root causes of congestion',
          'Viable policy & infrastructure solutions',
          'Cohesive long-term outlook',
        ],
        'targetGrammars': [
          'Cấu trúc đảo ngữ nhấn mạnh (Not only has rapid migration..., but...)',
          'Mệnh đề phân từ nguyên nhân – kết quả (Driven by..., Leading to...)',
          'Danh từ hóa học thuật (Nominalization: expansion, reliance, implementation)',
        ],
      },
      sampleText:
          'The accelerating pace of urbanization across developing megacities has placed unprecedented strain on transport infrastructure, resulting in chronic gridlock and hazardous air pollution. Driven primarily by rural-to-urban migration in search of higher wages and educational opportunities, metropolitan populations have expanded far more rapidly than public transit networks. Compounding this imbalance is the cultural and practical reliance on private motorbikes and cars, which stems from fragmented bus routes and unreliable timetables. Not only has this car-centric growth lengthened daily commutes, but it has also inflated healthcare costs associated with respiratory illnesses. Addressing such entrenched challenges requires coordinated structural reforms rather than temporary road-widening measures. First, municipal authorities must prioritize integrated mass transit—combining metro corridors with electric feeder buses and safe pedestrian zones—so that commuting without a private vehicle becomes genuinely faster and more affordable. Second, fiscal instruments such as congestion pricing in historic cores and subsidies for zero-emission transport can gradually shift commuter behavior while generating revenue for infrastructure maintenance. Equally important is decentralized urban planning that locates employment hubs and affordable housing near transit stations, reducing average travel distances altogether. Ultimately, sustainable urban mobility hinges on aligning public investment with long-term environmental stewardship.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-c1-002',
      externalId: 'cefr-write-c1-002',
      skillCode: 'writing.report_proposal',
      category: WritingPracticeItem.categoryReportProposal,
      cefrLevel: 'C1',
      title: 'Báo cáo thử nghiệm làm việc 4 ngày/tuần',
      prompt:
          'Your company recently completed a three-month trial of a four-day workweek. Write a formal report (220-260 words) to senior leadership evaluating the trial\'s impact on productivity and employee well-being, identifying operational risks, and recommending next steps.',
      rubricCriteria: {
        'minWords': 220,
        'maxWords': 260,
        'expectedPoints': [
          'Productivity & well-being findings',
          'Operational challenges observed',
          'Evidence-based recommendation',
        ],
        'targetGrammars': [
          'Ngôn ngữ báo cáo khách quan & bị động (It was observed that / Findings indicate)',
          'Mệnh đề nhượng bộ nâng cao (Notwithstanding / Albeit / Whereas)',
          'Cấu trúc khuyến nghị giả định (It is advisable that the board adopt...)',
        ],
      },
      sampleText:
          'Executive Overview: This report evaluates the three-month four-day workweek pilot conducted across product and operations teams to determine its feasibility for wider adoption. Key Findings: Quantitative metrics indicate that weekly deliverables remained stable at 98 percent of baseline output, whereas unnecessary internal meetings fell by nearly a third as staff streamlined communication. Concurrently, anonymous pulse surveys revealed a marked decline in self-reported burnout and a 15 percent improvement in retention intent. Operational Risks: Notwithstanding these encouraging outcomes, client-facing departments encountered noticeable bottlenecks on Fridays whenever urgent requests arose. Moreover, several junior specialists reported heightened intensity during the four working days, suggesting that compressed schedules can inadvertently erode focus if workloads are not recalibrated. Recommendations: Rather than implementing a uniform Friday closure immediately, it is advisable that leadership adopt a staggered four-day rotation across customer support units to preserve five-day service coverage. In parallel, department heads should audit recurring tasks and establish clear asynchronous protocols prior to expanding the policy company-wide. Subject to a six-month review of client satisfaction scores, the staggered model represents a compelling competitive advantage for attracting top talent without sacrificing service reliability.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-c1-003',
      externalId: 'cefr-write-c1-003',
      skillCode: 'writing.opinion_essay',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'C1',
      title: 'Trí tuệ nhân tạo trong giáo dục đại học',
      prompt:
          'Generative artificial intelligence is reshaping university assignments and academic research. Some educators fear it undermines critical thinking, while others view it as an indispensable learning partner. Write an essay (230-270 words) evaluating both perspectives and defending your position.',
      rubricCriteria: {
        'minWords': 230,
        'maxWords': 270,
        'expectedPoints': [
          'Risks to academic rigor',
          'Pedagogical opportunities of AI',
          'Nuanced personal thesis',
        ],
        'targetGrammars': [
          'Câu chẻ & nhấn mạnh học thuật (What determines the outcome is...)',
          'Động từ khuyết thiếu hàm ý sắc thái (may erode, ought to redesign)',
          'Liên kết lập luận đa tầng (Conversely, Provided that, Ultimately)',
        ],
      },
      sampleText:
          'The rapid proliferation of generative artificial intelligence across university campuses has ignited an urgent debate over the future of higher education. Critics rightly warn that uncritical reliance on automated text generation may erode students\' capacity for independent synthesis, rigorous argumentation, and original inquiry. When essays can be drafted in seconds, traditional take-home assessments risk measuring prompt fluency rather than genuine conceptual mastery. Conversely, proponents contend that prohibiting AI altogether is both unenforceable and short-sighted, given that graduates will inevitably enter workplaces where human-AI collaboration is standard practice. Used judiciously, intelligent tools can function as responsive tutors that clarify dense readings, surface counterarguments, and provide iterative feedback to non-native speakers. What determines whether artificial intelligence enriches or diminishes scholarship is not the software itself, but the pedagogical framework surrounding it. Consequently, universities ought to redesign assessment methods rather than cling to obsolete formats. Incorporating oral defenses, staged research portfolios, and transparent AI-usage disclosures encourages students to interrogate machine outputs critically instead of outsourcing their reasoning. Provided that institutions cultivate rigorous ethical literacy alongside technical fluency, generative AI can elevate higher education by freeing learners from mechanical drudgery to engage more deeply with complex human problems.',
    ),

    // ==========================================
    // C2 (2 đề, 260–320 từ)
    // ==========================================
    WritingPracticeItem(
      id: 'cefr-write-c2-001',
      externalId: 'cefr-write-c2-001',
      skillCode: 'writing.cause_solution',
      category: WritingPracticeItem.categoryEssay,
      cefrLevel: 'C2',
      title: 'Bảo tồn bản sắc văn hóa trong toàn cầu hóa',
      prompt:
          'As global media platforms and transnational commerce accelerate cultural convergence, many fear that local languages and heritage traditions are being homogenized. Write an essay (260-320 words) examining the tensions between globalization and cultural identity, and argue how societies can foster dynamic preservation without sliding into insularity.',
      rubricCriteria: {
        'minWords': 260,
        'maxWords': 320,
        'expectedPoints': [
          'Mechanics of cultural homogenization',
          'Critique of rigid insularity',
          'Vision for adaptive cultural stewardship',
        ],
        'targetGrammars': [
          'Đảo ngữ điều kiện & nhượng bộ nâng cao (Were societies to..., Tempting though it may be...)',
          'Mệnh đề quan hệ không xác định nâng cao (whereby, in which, by which)',
          'Sắc thái học thuật & ngôn ngữ thận trọng (hedging: arguably, far from being)',
        ],
      },
      sampleText:
          'The unprecedented reach of algorithmic streaming platforms and transnational consumer brands has intensified anxieties that regional languages, vernacular arts, and inherited customs are steadily dissolving into a uniform global monoculture. Arguably, this convergence is less the product of overt coercion than of structural asymmetry: dominant entertainment ecosystems command vast capital, rendering local storytelling economically precarious unless it conforms to international tropes. Yet, tempting though it may be to counter globalization through cultural protectionism, retreating into rigid insularity is neither feasible nor historically authentic. Living cultures have never existed as static museum exhibits; rather, they endure precisely through selective adaptation and dialogue with external influences. Were societies to treat heritage solely as an untouchable relic, younger generations would inevitably perceive tradition as irrelevant to contemporary aspiration. A more constructive path lies in dynamic preservation—a framework whereby public policy and digital innovation empower communities to reinterpret heritage on their own terms. Investing in bilingual education, open-access digital archives for endangered dialects, and local creative grants enables artisans and filmmakers to leverage global distribution channels without forfeiting linguistic or aesthetic distinctiveness. Indeed, global interest in regional cinema and culinary traditions demonstrates that specificity, far from being an obstacle to international resonance, is often its deepest source of appeal. Ultimately, safeguarding cultural identity in an interconnected era demands neither nostalgic isolation nor passive assimilation, but confident stewardship that allows inherited wisdom to evolve alongside modern life.',
    ),
    WritingPracticeItem(
      id: 'cefr-write-c2-002',
      externalId: 'cefr-write-c2-002',
      skillCode: 'writing.report_proposal',
      category: WritingPracticeItem.categoryReportProposal,
      cefrLevel: 'C2',
      title: 'Kiến nghị đạo đức dữ liệu cho đô thị thông minh',
      prompt:
          'A metropolitan council is deploying ubiquitous sensors and predictive analytics to optimize energy, policing, and transit. Write a policy proposal (260-320 words) critiquing the ethical and civic risks of unchecked urban surveillance and outlining an enforceable governance framework that safeguards citizen autonomy.',
      rubricCriteria: {
        'minWords': 260,
        'maxWords': 320,
        'expectedPoints': [
          'Ethical & civic surveillance risks',
          'Enforceable governance mechanisms',
          'Balance of efficiency and civic trust',
        ],
        'targetGrammars': [
          'Bàng thái cách & cấu trúc chính sách (It is imperative that the council mandate...)',
          'Cấu trúc song song & nhấn mạnh tu từ (Not merely..., but fundamentally...)',
          'Liên kết diễn ngôn chặt chẽ ở cấp độ đoạn (To that end, Absent such safeguards)',
        ],
      },
      sampleText:
          'Policy Context: While ubiquitous municipal sensors and predictive analytics promise substantial gains in grid efficiency and traffic flow, deploying them without stringent legal guardrails poses profound civic hazards. Unchecked data aggregation risks transforming public spaces into environments of pervasive surveillance, eroding the anonymity essential to free association and democratic dissent. Equally troubling is the opacity of proprietary algorithms, whose historical training data can quietly entrench socioeconomic bias in resource allocation and predictive policing. Absent robust oversight, technical efficiency is achieved not merely at the expense of individual privacy, but fundamentally at the cost of institutional legitimacy. Proposed Governance Framework: To reconcile urban innovation with constitutional rights, it is imperative that the council mandate three binding safeguards prior to full deployment. First, strict data minimization and edge-level anonymization must be embedded by design, ensuring that telemetry collected for transit or energy optimization cannot be retroactively linked to identifiable residents. Second, all high-impact municipal algorithms should undergo mandatory independent audits and be catalogued in a public registry detailing data provenance, error margins, and vendor accountability. Third, the city should establish a permanent Civic Data Trust—comprising legal scholars, technologists, and randomly selected residents—empowered to veto disproportionate surveillance procurements and enforce sunset clauses on temporary pilots. Conclusion: Smart infrastructure succeeds only when citizens remain active stakeholders rather than passive data subjects. Embedding transparent, enforceable ethics into municipal procurement will secure both technological resilience and enduring public trust.',
    ),
  ];
