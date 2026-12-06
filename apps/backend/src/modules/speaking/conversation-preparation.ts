export interface RoleplayTask {
  id: string;
  titleVi: string;
  titleEn: string;
  criteriaEn: string;
}

export interface RoleplayConfig {
  badgeLabel?: string;
  cefrLevel: 'A1' | 'A2' | 'B1' | 'B2' | 'C1' | 'C2';
  defaultVoice: 'standard' | 'ava' | 'brian';
  situationVi: string;
  learnerRole: string;
  aiPersona: string;
  openingInstruction: string;
  goalVi: string;
  goalEn: string;
  tasks: RoleplayTask[];
  isCustom?: boolean;
  ownerUserId?: string;
  iconKey?: string;
}

export interface TopicPreparation {
  goal: string;
  sceneImageUrl: string;
  vocabulary: { word: string; meaningVi: string; example: string; imageUrl?: string }[];
  phrases: { text: string; meaningVi: string }[];
  roleplay?: RoleplayConfig;
}

export interface RoleplaySeedScenario {
  code: string;
  title: string;
  text: string;
  difficulty: number;
  preparation: TopicPreparation & { roleplay: RoleplayConfig };
}

export const readingByTopic: Record<string, readonly string[]> = {
  'topic-1': ['read-aloud-2', 'read-aloud-3'],
  'topic-2': ['read-aloud-4'],
  'topic-3': ['read-aloud-5'],
  'topic-4': ['topic-read-aloud-1'],
  'topic-5': ['topic-read-aloud-2'],
  'topic-6': ['topic-read-aloud-3'],
  'topic-7': ['read-aloud-7'],
  'topic-8': ['read-aloud-6'],
  'topic-9': ['topic-read-aloud-1'],
  'topic-10': ['read-aloud-8'],
  'topic-11': ['read-aloud-9'],
  'topic-12': ['read-aloud-1'],
};

// Stable seed codes keep guidance independent of database-generated topic IDs.
export const conversationPreparations: Record<string, TopicPreparation> = {
  'topic-1': {
    goal: 'Giới thiệu tên, nơi sống và sở thích bằng những câu ngắn.',
    sceneImageUrl: '/media/learning/v1/images/topic-introduce-yourself.jpg',
    vocabulary: [
      { word: 'hometown', meaningVi: 'quê quán', example: 'My hometown is Hanoi.', imageUrl: '/media/learning/v1/images/vocab-hometown.jpg' },
      { word: 'student', meaningVi: 'học sinh, sinh viên', example: 'I am a university student.', imageUrl: '/media/learning/v1/images/vocab-student.jpg' },
      { word: 'live', meaningVi: 'sống, ở', example: 'I live in Ho Chi Minh City.' },
      { word: 'hobby', meaningVi: 'sở thích', example: 'My hobby is reading.', imageUrl: '/media/learning/v1/images/vocab-hobby.jpg' },
      { word: 'enjoy', meaningVi: 'yêu thích', example: 'I enjoy playing chess.' },
      { word: 'first name', meaningVi: 'tên riêng', example: 'My first name is Linh.' },
      { word: 'last name', meaningVi: 'họ', example: 'My last name is Nguyen.' },
      { word: 'grow up', meaningVi: 'lớn lên', example: 'I grew up in Da Nang.' },
      { word: 'study English', meaningVi: 'học tiếng Anh', example: 'I study English at university.' },
      { word: 'work as', meaningVi: 'làm nghề', example: 'I work as a designer.' },
      { word: 'friendly', meaningVi: 'thân thiện', example: 'I am a friendly person.' },
      { word: 'be interested in', meaningVi: 'quan tâm đến', example: 'I am interested in photography.' },
    ],
    phrases: [
      { text: 'My name is Linh.', meaningVi: 'Tôi tên là Linh.' },
      { text: 'I grew up in Da Nang.', meaningVi: 'Tôi lớn lên ở Đà Nẵng.' },
      { text: 'I live in Ho Chi Minh City now.', meaningVi: 'Hiện giờ tôi sống ở Thành phố Hồ Chí Minh.' },
      { text: 'I am a first-year university student.', meaningVi: 'Tôi là sinh viên năm nhất.' },
      { text: 'I work part-time at a café near my home.', meaningVi: 'Tôi làm bán thời gian tại một quán cà phê gần nhà.' },
      { text: 'In my free time, I enjoy taking photos.', meaningVi: 'Khi rảnh, tôi thích chụp ảnh.' },
      { text: 'I like meeting new people.', meaningVi: 'Tôi thích làm quen với những người mới.' },
      { text: 'I am learning English because I want to travel.', meaningVi: 'Tôi học tiếng Anh vì muốn đi du lịch.' },
    ],
  },
  'topic-2': {
    goal: 'Kể về một ngày thường của bạn và những hoạt động yêu thích.',
    sceneImageUrl: '/media/learning/v1/images/topic-my-day.jpg',
    vocabulary: [
      { word: 'wake up', meaningVi: 'thức dậy', example: 'I wake up at seven.', imageUrl: '/media/learning/v1/images/vocab-schedule.jpg' },
      { word: 'have breakfast', meaningVi: 'ăn sáng', example: 'I have breakfast at home.' },
      { word: 'usually', meaningVi: 'thường xuyên', example: 'I usually walk to school.', imageUrl: '/media/learning/v1/images/vocab-timetable.jpg' },
      { word: 'take a break', meaningVi: 'nghỉ giải lao', example: 'I take a break in the afternoon.' },
      { word: 'relax', meaningVi: 'thư giãn', example: 'I relax after dinner.' },
      { word: 'get dressed', meaningVi: 'mặc quần áo', example: 'I get dressed before breakfast.' },
      { word: 'leave home', meaningVi: 'rời nhà', example: 'I leave home at eight.' },
      { word: 'take the bus', meaningVi: 'đi xe buýt', example: 'I take the bus to school.' },
      { word: 'have lunch', meaningVi: 'ăn trưa', example: 'I have lunch with my friends.' },
      { word: 'finish work', meaningVi: 'tan làm', example: 'I finish work at five.' },
      { word: 'do homework', meaningVi: 'làm bài tập về nhà', example: 'I do homework after dinner.' },
      { word: 'go to bed', meaningVi: 'đi ngủ', example: 'I go to bed at ten.' },
    ],
    phrases: [
      { text: 'I usually wake up at seven in the morning.', meaningVi: 'Tôi thường thức dậy lúc bảy giờ sáng.' },
      { text: 'I get dressed and have breakfast at home.', meaningVi: 'Tôi thay quần áo và ăn sáng ở nhà.' },
      { text: 'After breakfast, I take the bus to school.', meaningVi: 'Sau bữa sáng, tôi đi xe buýt đến trường.' },
      { text: 'I have lunch with my friends at noon.', meaningVi: 'Tôi ăn trưa với bạn bè lúc mười hai giờ.' },
      { text: 'I take a short break after my afternoon class.', meaningVi: 'Tôi nghỉ một lát sau buổi học chiều.' },
      { text: 'I usually do my homework before dinner.', meaningVi: 'Tôi thường làm bài tập về nhà trước bữa tối.' },
      { text: 'In the evening, I like to read a book.', meaningVi: 'Vào buổi tối, tôi thích đọc sách.' },
      { text: 'My favourite part of the day is dinner because my family eats together.', meaningVi: 'Tôi thích nhất giờ ăn tối vì cả nhà cùng ăn cơm.' },
    ],
  },
  'topic-3': {
    goal: 'Giới thiệu các thành viên và những hoạt động gia đình thường làm cùng nhau.',
    sceneImageUrl: '/media/learning/v1/images/topic-my-family.jpg',
    vocabulary: [
      { word: 'parents', meaningVi: 'bố mẹ', example: 'I live with my parents.', imageUrl: '/media/learning/v1/images/vocab-family.jpg' },
      { word: 'brother', meaningVi: 'anh, em trai', example: 'I have one younger brother.' },
      { word: 'sister', meaningVi: 'chị, em gái', example: 'My sister is a student.' },
      { word: 'together', meaningVi: 'cùng nhau', example: 'We have dinner together.' },
      { word: 'close to', meaningVi: 'thân thiết với', example: 'I am close to my mother.' },
      { word: 'grandparents', meaningVi: 'ông bà', example: 'I visit my grandparents on Sundays.' },
      { word: 'only child', meaningVi: 'con một', example: 'I am an only child.' },
      { word: 'cousin', meaningVi: 'anh, chị, em họ', example: 'My cousin lives nearby.' },
      { word: 'family member', meaningVi: 'thành viên gia đình', example: 'Each family member helps with dinner.' },
      { word: 'look after', meaningVi: 'chăm sóc', example: 'I look after my younger sister.' },
      { word: 'spend time with', meaningVi: 'dành thời gian cùng', example: 'I spend time with my family at weekends.' },
      { word: 'family meal', meaningVi: 'bữa cơm gia đình', example: 'We share a family meal on Sundays.' },
    ],
    phrases: [
      { text: 'There are four people in my family.', meaningVi: 'Gia đình tôi có bốn người.' },
      { text: 'I live with my parents and my younger brother.', meaningVi: 'Tôi sống cùng bố mẹ và em trai.' },
      { text: 'My mother works at a hospital.', meaningVi: 'Mẹ tôi làm việc ở bệnh viện.' },
      { text: 'My brother and I help our parents cook dinner.', meaningVi: 'Anh em tôi giúp bố mẹ nấu bữa tối.' },
      { text: 'We usually eat dinner together.', meaningVi: 'Chúng tôi thường ăn tối cùng nhau.' },
      { text: 'We visit our grandparents on Sundays.', meaningVi: 'Chúng tôi thăm ông bà vào Chủ nhật.' },
      { text: 'I am close to my brother because we like the same games.', meaningVi: 'Tôi thân với em trai vì cả hai thích những trò chơi giống nhau.' },
      { text: 'I like spending time with my family at weekends.', meaningVi: 'Tôi thích dành thời gian cùng gia đình vào cuối tuần.' },
    ],
  },
  'topic-4': {
    goal: 'Nói về sở thích, tần suất và lý do bạn yêu thích hoạt động đó.',
    sceneImageUrl: '/media/learning/v1/images/topic-my-hobbies.jpg',
    vocabulary: [
      { word: 'free time', meaningVi: 'thời gian rảnh', example: 'I read books in my free time.', imageUrl: '/media/learning/v1/images/vocab-park.jpg' },
      { word: 'reading', meaningVi: 'việc đọc sách', example: 'Reading is my favourite hobby.', imageUrl: '/media/learning/v1/images/vocab-hobby.jpg' },
      { word: 'practice', meaningVi: 'luyện tập', example: 'I practice playing the guitar every day.' },
      { word: 'twice a week', meaningVi: 'hai lần một tuần', example: 'I play football twice a week.' },
      { word: 'relaxing', meaningVi: 'giúp thư giãn', example: 'I find painting relaxing.' },
      { word: 'take photos', meaningVi: 'chụp ảnh', example: 'I like to take photos of flowers.' },
      { word: 'go swimming', meaningVi: 'đi bơi', example: 'I go swimming on Saturdays.' },
      { word: 'play an instrument', meaningVi: 'chơi nhạc cụ', example: 'I play an instrument in my free time.' },
      { word: 'once a week', meaningVi: 'mỗi tuần một lần', example: 'I go cycling once a week.' },
      { word: 'join a club', meaningVi: 'tham gia câu lạc bộ', example: 'I want to join a book club.' },
      { word: 'get better at', meaningVi: 'tiến bộ trong việc', example: 'I want to get better at drawing.' },
      { word: 'keep fit', meaningVi: 'giữ dáng, giữ sức khoẻ', example: 'I go jogging to keep fit.' },
    ],
    phrases: [
      { text: 'My favourite hobby is taking photos.', meaningVi: 'Tôi thích chụp ảnh nhất.' },
      { text: 'I started taking photos when I was fifteen.', meaningVi: 'Tôi bắt đầu chụp ảnh khi mười lăm tuổi.' },
      { text: 'I usually take photos in the park near my home.', meaningVi: 'Tôi thường chụp ảnh ở công viên gần nhà.' },
      { text: 'I go swimming twice a week.', meaningVi: 'Tôi đi bơi hai lần mỗi tuần.' },
      { text: 'I sometimes play football with my friends after school.', meaningVi: 'Đôi khi tôi chơi bóng đá với bạn bè sau giờ học.' },
      { text: 'I enjoy reading because it helps me relax.', meaningVi: 'Tôi thích đọc sách vì nó giúp tôi thư giãn.' },
      { text: 'I want to get better at playing the guitar.', meaningVi: 'Tôi muốn chơi đàn ghi-ta giỏi hơn.' },
      { text: 'I would like to join a book club this year.', meaningVi: 'Năm nay tôi muốn tham gia một câu lạc bộ đọc sách.' },
    ],
  },
  'topic-5': {
    goal: 'Miêu tả món ăn yêu thích, hương vị và lúc bạn thường ăn món đó.',
    sceneImageUrl: '/media/learning/v1/images/topic-favourite-food.jpg',
    vocabulary: [
      { word: 'dish', meaningVi: 'món ăn', example: 'Pho is my favourite dish.', imageUrl: '/media/learning/v1/images/vocab-dish.jpg' },
      { word: 'delicious', meaningVi: 'ngon', example: 'The soup is delicious.' },
      { word: 'spicy', meaningVi: 'cay', example: 'I like spicy food.' },
      { word: 'sweet', meaningVi: 'ngọt', example: 'This cake is sweet.' },
      { word: 'ingredients', meaningVi: 'nguyên liệu', example: 'The main ingredients are rice and chicken.' },
      { word: 'salty', meaningVi: 'mặn', example: 'The noodles are a little salty.' },
      { word: 'crispy', meaningVi: 'giòn', example: 'The fried tofu is crispy.' },
      { word: 'fresh', meaningVi: 'tươi', example: 'I make this salad with fresh vegetables.' },
      { word: 'sauce', meaningVi: 'nước xốt', example: 'I like the sweet sauce on the chicken.' },
      { word: 'home-cooked', meaningVi: 'nấu tại nhà', example: 'I prefer home-cooked meals.' },
      { word: 'order', meaningVi: 'gọi món', example: 'I usually order noodle soup.', imageUrl: '/media/learning/v1/images/vocab-order.jpg' },
      { word: 'go well with', meaningVi: 'hợp với, ăn kèm ngon với', example: 'This dish goes well with rice.' },
    ],
    phrases: [
      { text: 'My favourite food is chicken pho.', meaningVi: 'Món ăn tôi thích nhất là phở gà.' },
      { text: 'The soup has a light, sweet taste.', meaningVi: 'Nước dùng có vị ngọt thanh.' },
      { text: 'I like adding a little lime juice to my pho.', meaningVi: 'Tôi thích vắt một ít chanh vào phở.' },
      { text: 'This dish is made with rice noodles, chicken and fresh herbs.', meaningVi: 'Món này được làm từ bánh phở, thịt gà và rau thơm tươi.' },
      { text: 'I usually eat pho for breakfast on Sundays.', meaningVi: 'Tôi thường ăn phở vào bữa sáng Chủ nhật.' },
      { text: 'I order it at a small restaurant near my home.', meaningVi: 'Tôi gọi món này ở một quán nhỏ gần nhà.' },
      { text: 'I also like spring rolls because they are crispy.', meaningVi: 'Tôi cũng thích chả giò vì chúng giòn.' },
      { text: 'When I eat at home, I like to cook rice with vegetables.', meaningVi: 'Khi ăn ở nhà, tôi thích nấu cơm và làm món rau.' },
    ],
  },
  'topic-6': {
    goal: 'Giới thiệu nơi bạn sống và điều bạn thích ở khu vực đó.',
    sceneImageUrl: '/media/learning/v1/images/topic-where-i-live.jpg',
    vocabulary: [
      { word: 'neighbourhood', meaningVi: 'khu phố', example: 'My neighbourhood is quiet.', imageUrl: '/media/learning/v1/images/vocab-neighbourhood.jpg' },
      { word: 'nearby', meaningVi: 'gần đây', example: 'There is a park nearby.', imageUrl: '/media/learning/v1/images/vocab-park.jpg' },
      { word: 'peaceful', meaningVi: 'yên bình', example: 'My town is peaceful.' },
      { word: 'busy', meaningVi: 'nhộn nhịp', example: 'The city centre is busy.' },
      { word: 'convenient', meaningVi: 'thuận tiện', example: 'Living here is convenient.' },
      { word: 'apartment', meaningVi: 'căn hộ', example: 'I live in a small apartment.' },
      { word: 'city centre', meaningVi: 'trung tâm thành phố', example: 'My home is close to the city centre.' },
      { word: 'public transport', meaningVi: 'phương tiện công cộng', example: 'Public transport is good in my area.' },
      { word: 'local market', meaningVi: 'chợ địa phương', example: 'I buy fruit at the local market.' },
      { word: 'within walking distance', meaningVi: 'đủ gần để đi bộ', example: 'The library is within walking distance.' },
      { word: 'across from', meaningVi: 'đối diện', example: 'The park is across from my building.' },
      { word: 'move to', meaningVi: 'chuyển đến', example: 'I want to move to a quieter area.' },
    ],
    phrases: [
      { text: 'I live in a small apartment with my family.', meaningVi: 'Tôi sống trong một căn hộ nhỏ cùng gia đình.' },
      { text: 'My neighbourhood is quiet in the evening.', meaningVi: 'Khu phố của tôi yên tĩnh vào buổi tối.' },
      { text: 'There is a park across from my building.', meaningVi: 'Có một công viên đối diện tòa nhà tôi ở.' },
      { text: 'The local market is a five-minute walk from my home.', meaningVi: 'Từ nhà tôi đi bộ đến chợ mất năm phút.' },
      { text: 'I can take the bus to the city centre.', meaningVi: 'Tôi có thể đi xe buýt đến trung tâm thành phố.' },
      { text: 'I often walk around the park after dinner.', meaningVi: 'Tôi thường đi dạo quanh công viên sau bữa tối.' },
      { text: 'The main road gets busy in the morning.', meaningVi: 'Đường lớn thường đông xe vào buổi sáng.' },
      { text: 'What I like most about my neighbourhood is that everything is close by.', meaningVi: 'Điều tôi thích nhất ở khu phố là mọi thứ đều ở gần.' },
    ],
  },
  'topic-7': {
    goal: 'Kể về một chuyến du lịch đáng nhớ và điểm đến bạn muốn khám phá tiếp theo.',
    sceneImageUrl: '/media/learning/v1/images/topic-travel-holidays.jpg',
    vocabulary: [
      { word: 'holiday', meaningVi: 'kỳ nghỉ', example: 'We went to Da Nang on our summer holiday.', imageUrl: '/media/learning/v1/images/topic-travel-holidays.jpg' },
      { word: 'suitcase', meaningVi: 'va-li', example: 'I packed my suitcase the night before the trip.' },
      { word: 'sightseeing', meaningVi: 'ngắm cảnh, tham quan', example: 'We spent the morning sightseeing in the old town.' },
      { word: 'local food', meaningVi: 'ẩm thực địa phương', example: 'I love trying local food when I travel.', imageUrl: '/media/learning/v1/images/vocab-dish.jpg' },
      { word: 'beach', meaningVi: 'bãi biển', example: 'We walked along the beach at sunset.' },
      { word: 'souvenir', meaningVi: 'quà lưu niệm', example: 'I bought a small souvenir for my sister.' },
      { word: 'take a trip', meaningVi: 'đi một chuyến du lịch', example: 'My family takes a trip together every summer.' },
      { word: 'book a hotel', meaningVi: 'đặt phòng khách sạn', example: 'We booked a hotel near the sea.' },
      { word: 'by train', meaningVi: 'bằng tàu hỏa', example: 'Travelling by train is comfortable and scenic.' },
      { word: 'memorable', meaningVi: 'đáng nhớ', example: 'It was a very memorable trip with my friends.' },
    ],
    phrases: [
      { text: 'Last summer, I travelled to Da Nang with my family.', meaningVi: 'Mùa hè năm ngoái, tôi đã đi du lịch Đà Nẵng cùng gia đình.' },
      { text: 'We stayed in a small hotel near the beach for three days.', meaningVi: 'Chúng tôi ở một khách sạn nhỏ gần biển trong ba ngày.' },
      { text: 'During the trip, we went sightseeing and took lots of photos.', meaningVi: 'Trong chuyến đi, chúng tôi đi ngắm cảnh và chụp rất nhiều ảnh.' },
      { text: 'We also tried delicious local seafood at a night market.', meaningVi: 'Chúng tôi cũng thử hải sản địa phương rất ngon ở chợ đêm.' },
      { text: 'The weather was sunny and warm every day.', meaningVi: 'Thời tiết ngày nào cũng nắng ấm.' },
      { text: 'Next year, I would love to visit Da Lat or Hue.', meaningVi: 'Năm sau, tôi rất muốn đến thăm Đà Lạt hoặc Huế.' },
    ],
  },
  'topic-8': {
    goal: 'Chia sẻ về phong cách trang phục, thói quen mua sắm tại cửa hàng và trực tuyến.',
    sceneImageUrl: '/media/learning/v1/images/topic-shopping-clothes.jpg',
    vocabulary: [
      { word: 'comfortable', meaningVi: 'thoải mái', example: 'I prefer wearing comfortable clothes to class.', imageUrl: '/media/learning/v1/images/topic-shopping-clothes.jpg' },
      { word: 'T-shirt', meaningVi: 'áo phông', example: 'He is wearing a white T-shirt and jeans.' },
      { word: 'jacket', meaningVi: 'áo khoác', example: 'Bring a warm jacket for the evening.' },
      { word: 'discount', meaningVi: 'giảm giá', example: 'I bought this coat at a twenty percent discount.' },
      { word: 'try on', meaningVi: 'mặc thử', example: 'Can I try on this shirt in a medium size?' },
      { word: 'fit', meaningVi: 'vừa vặn', example: 'These shoes fit me very well.' },
      { word: 'shop online', meaningVi: 'mua sắm trực tuyến', example: 'Many students shop online to save time.' },
      { word: 'shopping mall', meaningVi: 'trung tâm thương mại', example: 'We went to the shopping mall on Saturday.' },
      { word: 'reasonable price', meaningVi: 'giá cả hợp lý', example: 'This shop sells good clothes at a reasonable price.' },
      { word: 'compare prices', meaningVi: 'so sánh giá', example: 'I always compare prices before buying shoes.' },
    ],
    phrases: [
      { text: 'I usually wear a T-shirt, jeans and sneakers every day.', meaningVi: 'Tôi thường mặc áo phông, quần bò và giày thể thao hằng ngày.' },
      { text: 'I like clothes that are simple and comfortable.', meaningVi: 'Tôi thích những trang phục đơn giản và thoải mái.' },
      { text: 'I often buy books and small items online because it is convenient.', meaningVi: 'Tôi thường mua sách và đồ nhỏ trực tuyến vì rất tiện lợi.' },
      { text: 'However, I prefer buying clothes at a store so I can try them on.', meaningVi: 'Tuy nhiên, tôi thích mua quần áo ở cửa hàng hơn để có thể mặc thử.' },
      { text: 'I usually look for discounts during weekend sales.', meaningVi: 'Tôi thường tìm các đợt giảm giá vào cuối tuần.' },
      { text: 'Last month, I bought a warm jacket at a very reasonable price.', meaningVi: 'Tháng trước, tôi mua được một chiếc áo khoác ấm với giá rất hợp lý.' },
    ],
  },
  'topic-9': {
    goal: 'Nói về môn thể thao bạn yêu thích và những thói quen giữ gìn sức khỏe mỗi ngày.',
    sceneImageUrl: '/media/learning/v1/images/topic-health-sports.jpg',
    vocabulary: [
      { word: 'badminton', meaningVi: 'cầu lông', example: 'I play badminton with my classmates after school.', imageUrl: '/media/learning/v1/images/topic-health-sports.jpg' },
      { word: 'go jogging', meaningVi: 'chạy bộ chậm', example: 'She goes jogging in the park every morning.', imageUrl: '/media/learning/v1/images/vocab-park.jpg' },
      { word: 'stay healthy', meaningVi: 'giữ gìn sức khỏe', example: 'Eating vegetables helps us stay healthy.' },
      { word: 'work out', meaningVi: 'tập thể dục', example: 'He works out three times a week.' },
      { word: 'energy', meaningVi: 'năng lượng', example: 'Morning exercise gives me more energy for the day.' },
      { word: 'enough sleep', meaningVi: 'ngủ đủ giấc', example: 'Getting enough sleep is important for students.' },
      { word: 'drink water', meaningVi: 'uống nước', example: 'I always carry a bottle to drink water during class.' },
      { word: 'team sport', meaningVi: 'môn thể thao đồng đội', example: 'Football is a popular team sport.' },
      { word: 'reduce stress', meaningVi: 'giảm căng thẳng', example: 'Playing sports helps me reduce stress after exams.' },
      { word: 'balanced diet', meaningVi: 'chế độ ăn cân bằng', example: 'I try to keep a balanced diet with fruit and fish.' },
    ],
    phrases: [
      { text: 'My favourite sport is badminton because it is fun and easy to play.', meaningVi: 'Môn thể thao tôi thích nhất là cầu lông vì nó vui và dễ chơi.' },
      { text: 'I usually play badminton with my friends three times a week.', meaningVi: 'Tôi thường chơi cầu lông với bạn bè ba lần một tuần.' },
      { text: 'On Sunday mornings, I also go jogging in the park near my house.', meaningVi: 'Vào sáng Chủ nhật, tôi cũng chạy bộ ở công viên gần nhà.' },
      { text: 'Exercising regularly gives me energy and helps me reduce stress.', meaningVi: 'Tập thể dục đều đặn giúp tôi có năng lượng và giảm căng thẳng.' },
      { text: 'To stay healthy, I drink plenty of water and eat fresh fruit every day.', meaningVi: 'Để giữ sức khỏe, tôi uống nhiều nước và ăn trái cây tươi mỗi ngày.' },
      { text: 'I also try to get seven or eight hours of sleep every night.', meaningVi: 'Tôi cũng cố gắng ngủ đủ bảy đến tám tiếng mỗi đêm.' },
    ],
  },
  'topic-10': {
    goal: 'Chia sẻ về việc học hiện tại, cách bạn luyện tiếng Anh và mục tiêu nghề nghiệp tương lai.',
    sceneImageUrl: '/media/learning/v1/images/topic-study-plans.jpg',
    vocabulary: [
      { word: 'major', meaningVi: 'chuyên ngành học', example: 'My major at university is computer science.', imageUrl: '/media/learning/v1/images/topic-study-plans.jpg' },
      { word: 'improve', meaningVi: 'cải thiện, nâng cao', example: 'I want to improve my English speaking skills.' },
      { word: 'career', meaningVi: 'sự nghiệp, nghề nghiệp', example: 'Good communication skills are useful for my future career.' },
      { word: 'goal', meaningVi: 'mục tiêu', example: 'My goal this year is to reach the B2 level.' },
      { word: 'schedule', meaningVi: 'lịch học, thời gian biểu', example: 'I follow a daily study schedule.', imageUrl: '/media/learning/v1/images/vocab-schedule.jpg' },
      { word: 'software engineer', meaningVi: 'kỹ sư phần mềm', example: 'She hopes to become a software engineer after graduation.' },
      { word: 'take notes', meaningVi: 'ghi chép bài', example: 'I always take notes during lectures.' },
      { word: 'graduate', meaningVi: 'tốt nghiệp', example: 'I will graduate from university next year.' },
      { word: 'apply for', meaningVi: 'ứng tuyển vào', example: 'He plans to apply for an internship this summer.' },
      { word: 'confident', meaningVi: 'tự tin', example: 'Daily practice makes me more confident when speaking.' },
    ],
    phrases: [
      { text: 'I am currently studying information technology at university.', meaningVi: 'Hiện tại tôi đang học ngành công nghệ thông tin ở trường đại học.' },
      { text: 'I practice English for twenty minutes every evening on LingoRoad.', meaningVi: 'Tôi luyện tiếng Anh hai mươi phút mỗi tối trên LingoRoad.' },
      { text: 'Listening to short dialogues and reading articles help me learn new words.', meaningVi: 'Nghe hội thoại ngắn và đọc bài báo giúp tôi học thêm từ mới.' },
      { text: 'My goal this year is to speak English more fluently and confidently.', meaningVi: 'Mục tiêu năm nay của tôi là nói tiếng Anh trôi chảy và tự tin hơn.' },
      { text: 'After I graduate, I want to work as a software engineer.', meaningVi: 'Sau khi tốt nghiệp, tôi muốn làm kỹ sư phần mềm.' },
      { text: 'Knowing English well will help me read technical documents and work with international teams.', meaningVi: 'Giỏi tiếng Anh sẽ giúp tôi đọc tài liệu kỹ thuật và làm việc với các nhóm quốc tế.' },
    ],
  },
  'topic-11': {
    goal: 'Miêu tả thời tiết hôm nay, mùa bạn yêu thích nhất và các hoạt động theo thời tiết.',
    sceneImageUrl: '/media/learning/v1/images/topic-weather-seasons.jpg',
    vocabulary: [
      { word: 'season', meaningVi: 'mùa trong năm', example: 'Autumn is my favourite season of the year.', imageUrl: '/media/learning/v1/images/topic-weather-seasons.jpg' },
      { word: 'sunny', meaningVi: 'nắng đẹp', example: 'It is sunny and warm this morning.' },
      { word: 'breeze', meaningVi: 'gió nhẹ', example: 'There is a cool breeze from the lake in the evening.' },
      { word: 'rainy', meaningVi: 'có mưa', example: 'On rainy days, I like staying home and reading.' },
      { word: 'temperature', meaningVi: 'nhiệt độ', example: 'The temperature today is around twenty-four degrees.' },
      { word: 'autumn', meaningVi: 'mùa thu', example: 'The weather in autumn is cool and pleasant.' },
      { word: 'umbrella', meaningVi: 'chiếc ô', example: 'Remember to bring an umbrella in summer.' },
      { word: 'clear sky', meaningVi: 'bầu trời quang đãng', example: 'We took photos under the clear blue sky.' },
      { word: 'outdoor activity', meaningVi: 'hoạt động ngoài trời', example: 'Cool weather is great for outdoor activities.', imageUrl: '/media/learning/v1/images/vocab-park.jpg' },
      { word: 'forecast', meaningVi: 'dự báo thời tiết', example: 'I check the weather forecast before going out.' },
    ],
    phrases: [
      { text: 'Today the weather is warm and sunny with a light breeze.', meaningVi: 'Hôm nay thời tiết nắng ấm và có gió nhẹ.' },
      { text: 'My favourite season is autumn because the air is cool and fresh.', meaningVi: 'Mùa tôi thích nhất là mùa thu vì không khí mát mẻ và trong lành.' },
      { text: 'In autumn, I enjoy walking around the lake with my friends.', meaningVi: 'Vào mùa thu, tôi thích đi dạo quanh hồ cùng bạn bè.' },
      { text: 'When it is sunny, I like going to the park or riding my bicycle.', meaningVi: 'Khi trời nắng đẹp, tôi thích ra công viên hoặc đạp xe.' },
      { text: 'On rainy days, I prefer staying indoors with a cup of hot tea and a good book.', meaningVi: 'Vào những ngày mưa, tôi thích ở trong nhà với một tách trà nóng và một cuốn sách hay.' },
      { text: 'I always check the weather forecast on my phone before leaving home.', meaningVi: 'Tôi luôn xem dự báo thời tiết trên điện thoại trước khi ra khỏi nhà.' },
    ],
  },
  'topic-12': {
    goal: 'Nói về các thiết bị công nghệ và ứng dụng hữu ích giúp bạn học tập, làm việc hằng ngày.',
    sceneImageUrl: '/media/learning/v1/images/topic-technology-daily.jpg',
    vocabulary: [
      { word: 'smartphone', meaningVi: 'điện thoại thông minh', example: 'I use my smartphone to learn vocabulary on the bus.', imageUrl: '/media/learning/v1/images/topic-technology-daily.jpg' },
      { word: 'laptop', meaningVi: 'máy tính xách tay', example: 'My laptop is essential for writing reports and coding.' },
      { word: 'application', meaningVi: 'ứng dụng', example: 'This learning application helps me practice pronunciation.' },
      { word: 'look up', meaningVi: 'tra cứu', example: 'I can look up new English words in seconds.' },
      { word: 'stay connected', meaningVi: 'giữ kết nối', example: 'Video calls help me stay connected with my family.' },
      { word: 'headphones', meaningVi: 'tai nghe', example: 'I wear headphones when listening to English podcasts.' },
      { word: 'online course', meaningVi: 'khóa học trực tuyến', example: 'She is taking an online course in design.' },
      { word: 'save time', meaningVi: 'tiết kiệm thời gian', example: 'Digital tools help students save time.' },
      { word: 'screen time', meaningVi: 'thời gian dùng màn hình', example: 'I try to limit my screen time before bed.' },
      { word: 'useful', meaningVi: 'hữu ích', example: 'AI tutors are very useful for daily speaking practice.' },
    ],
    phrases: [
      { text: 'The device I use most every day is my laptop and my smartphone.', meaningVi: 'Thiết bị tôi dùng nhiều nhất mỗi ngày là máy tính xách tay và điện thoại thông minh.' },
      { text: 'I use my laptop for university assignments and online courses.', meaningVi: 'Tôi dùng máy tính xách tay để làm bài tập đại học và học các khóa trực tuyến.' },
      { text: 'On my smartphone, I use language apps to practice English listening and speaking.', meaningVi: 'Trên điện thoại, tôi dùng ứng dụng học ngôn ngữ để luyện nghe và nói tiếng Anh.' },
      { text: 'Technology makes it very easy to look up information and learn anywhere.', meaningVi: 'Công nghệ giúp việc tra cứu thông tin và học ở bất cứ đâu trở nên rất dễ dàng.' },
      { text: 'It also helps me stay connected with my classmates and family.', meaningVi: 'Nó cũng giúp tôi giữ kết nối với bạn cùng lớp và gia đình.' },
      { text: 'At night, I put my phone away thirty minutes before sleeping to rest my eyes.', meaningVi: 'Buổi tối, tôi cất điện thoại ba mươi phút trước khi ngủ để mắt được nghỉ ngơi.' },
    ],
  },
};

export const roleplayScenarios: readonly RoleplaySeedScenario[] = [
  {
    code: 'roleplay-1',
    title: 'Gặp một người bạn mới',
    text: 'Meet a new friend at a birthday party in San Francisco and have a warm, casual conversation.',
    difficulty: 1,
    preparation: {
      goal: 'Trò chuyện thân mật với người bạn mới của bạn.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-friend.png',
      roleplay: {
        badgeLabel: 'Khởi đầu',
        cefrLevel: 'A1',
        defaultVoice: 'ava',
        situationVi:
          'Bạn của bạn là Amy đã mời bạn đến dự tiệc sinh nhật của cô ấy ở San Francisco. Bạn đang ở bữa tiệc và Amy vừa giới thiệu bạn với Maya — một người bạn thân của cô ấy. Bây giờ hai bạn đang làm quen với nhau.',
        learnerRole: 'A friendly guest attending Amy’s birthday party in San Francisco.',
        aiPersona: 'Maya, Amy’s warm and cheerful friend from San Francisco who works in graphic design.',
        openingInstruction: 'Greet the learner warmly at Amy’s birthday party, introduce yourself as Maya, and ask how they know Amy.',
        goalVi: 'Trò chuyện thân mật với người bạn mới của bạn',
        goalEn: 'Have a casual conversation with your new friend',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Hỏi người bạn mới của bạn một câu hỏi',
            titleEn: 'Ask your new friend a question',
            criteriaEn: 'The learner asks Maya at least one question about herself, her job, hobbies, or how she knows Amy.',
          },
          {
            id: 'task-2',
            titleVi: 'Trò chuyện về quê hương của bạn',
            titleEn: 'Chat about your hometown',
            criteriaEn: 'The learner mentions where they are from or shares a detail about their hometown or city.',
          },
          {
            id: 'task-3',
            titleVi: 'Đề xuất một hoạt động du lịch thú vị ở quê hương của bạn',
            titleEn: 'Suggest a fun tourist activity in your hometown',
            criteriaEn: 'The learner recommends a place to visit, local food to try, or a fun activity in their hometown.',
          },
        ],
      },
      vocabulary: [
        { word: 'introduce', meaningVi: 'giới thiệu', example: 'Amy introduced us at the party.' },
        { word: 'hometown', meaningVi: 'quê hương', example: 'My hometown is famous for beaches.', imageUrl: '/media/learning/v1/images/vocab-hometown.jpg' },
        { word: 'recommend', meaningVi: 'gợi ý, đề xuất', example: 'I recommend trying street food in Hanoi.' },
        { word: 'local food', meaningVi: 'ẩm thực địa phương', example: 'Visitors love our local food.', imageUrl: '/media/learning/v1/images/vocab-dish.jpg' },
        { word: 'walk around', meaningVi: 'đi dạo quanh', example: 'You can walk around the old quarter.' },
        { word: 'atmosphere', meaningVi: 'bầu không khí', example: 'The party has a great atmosphere.' },
      ],
      phrases: [
        { text: 'It is really nice to meet you! How do you know Amy?', meaningVi: 'Rất vui được gặp bạn! Bạn quen Amy như thế nào vậy?' },
        { text: 'What do you do for work here in San Francisco?', meaningVi: 'Bạn làm công việc gì ở San Francisco?' },
        { text: 'I am from Vietnam, and I grew up in Da Nang.', meaningVi: 'Mình đến từ Việt Nam và lớn lên ở Đà Nẵng.' },
        { text: 'My hometown is peaceful and famous for beautiful beaches.', meaningVi: 'Quê mình yên bình và nổi tiếng với những bãi biển đẹp.' },
        { text: 'If you ever visit, you should definitely try local noodle soup.', meaningVi: 'Nếu có dịp ghé thăm, bạn nhất định nên thử món bún phở địa phương.' },
        { text: 'I recommend taking an evening walk along the river.', meaningVi: 'Mình gợi ý bạn nên đi dạo buổi tối dọc bờ sông.' },
      ],
    },
  },
  {
    code: 'roleplay-2',
    title: 'Tại một quán hamburger',
    text: 'Order a burger combo, customize your meal, and pay at a casual burger restaurant.',
    difficulty: 1,
    preparation: {
      goal: 'Gọi bữa ăn trọn vẹn và tùy chỉnh món theo ý thích tại quầy.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-burger.png',
      roleplay: {
        cefrLevel: 'A1',
        defaultVoice: 'brian',
        situationVi:
          'Buổi trưa cuối tuần, bạn ghé vào một quán hamburger nhộn nhịp trong trung tâm thành phố. Bạn đang đứng trước quầy gọi món và nhân viên thu ngân vừa mỉm cười chào bạn.',
        learnerRole: 'A hungry customer ordering lunch at a burger restaurant counter.',
        aiPersona: 'Leo, an upbeat cashier at Sunny Burger who helps customers choose combos, sides, and drinks.',
        openingInstruction: 'Welcome the customer to Sunny Burger and ask what they would like to order today.',
        goalVi: 'Gọi món hamburger kèm đồ uống tại quầy thu ngân',
        goalEn: 'Order a burger meal and drink at the counter',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Gọi một món hamburger và đồ uống',
            titleEn: 'Order a burger and a drink',
            criteriaEn: 'The learner orders any burger and a drink.',
          },
          {
            id: 'task-2',
            titleVi: 'Yêu cầu thêm hoặc bớt một nguyên liệu',
            titleEn: 'Ask to add or remove an ingredient',
            criteriaEn: 'The learner customizes their order, such as extra cheese, no onions, no pickles, or less ice.',
          },
          {
            id: 'task-3',
            titleVi: 'Chọn ăn tại quán hoặc mang đi và hỏi tổng tiền',
            titleEn: 'Choose dine-in or takeaway and ask for the total',
            criteriaEn: 'The learner states whether the order is for here (dine-in) or to go (takeaway) and asks how much it costs or how to pay.',
          },
        ],
      },
      vocabulary: [
        { word: 'combo meal', meaningVi: 'phần ăn kết hợp', example: 'Can I get the cheeseburger combo meal?', imageUrl: '/media/learning/v1/images/vocab-menu.jpg' },
        { word: 'onions', meaningVi: 'hành tây', example: 'No onions, please.' },
        { word: 'extra cheese', meaningVi: 'thêm phô mai', example: 'Could you add extra cheese?' },
        { word: 'for here', meaningVi: 'ăn tại quán', example: 'It is for here, please.', imageUrl: '/media/learning/v1/images/vocab-order.jpg' },
        { word: 'to go', meaningVi: 'mang đi', example: 'Can I get that to go?' },
        { word: 'pay by card', meaningVi: 'thanh toán bằng thẻ', example: 'Can I pay by card?', imageUrl: '/media/learning/v1/images/vocab-pay.jpg' },
      ],
      phrases: [
        { text: 'Hi! Could I have a classic cheeseburger and an iced tea, please?', meaningVi: 'Xin chào! Cho tôi một hamburger phô mai và một trà đá nhé?' },
        { text: 'Could you make it without onions, please?', meaningVi: 'Bạn có thể làm không hành tây giúp tôi được không?' },
        { text: 'Can I add extra cheese and French fries?', meaningVi: 'Tôi có thể gọi thêm phô mai và khoai tây chiên không?' },
        { text: 'I will have it for here, please.', meaningVi: 'Tôi dùng tại quán nhé.' },
        { text: 'How much is the total? Can I pay by card?', meaningVi: 'Tổng cộng hết bao nhiêu vậy? Tôi trả bằng thẻ được không?' },
      ],
    },
  },
  {
    code: 'roleplay-3',
    title: 'Tại cửa hàng giày thể thao',
    text: 'Ask a store associate for running shoes in your size, try them on, and ask about discounts or exchanges.',
    difficulty: 2,
    preparation: {
      goal: 'Tìm đôi giày phù hợp kích cỡ, màu sắc và kiểm tra chính sách đổi trả.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-sneaker.png',
      roleplay: {
        cefrLevel: 'A2',
        defaultVoice: 'standard',
        situationVi:
          'Bạn đang ở một cửa hàng đồ thể thao lớn để tìm mua một đôi giày chạy bộ mới. Nhân viên bán hàng vừa tiến lại gần để hỗ trợ bạn chọn mẫu giày phù hợp.',
        learnerRole: 'A shopper looking for a comfortable pair of running shoes.',
        aiPersona: 'Noah, a helpful footwear specialist at a sportswear store who knows sizes, colors, and store promotions.',
        openingInstruction: 'Greet the shopper in the shoe aisle and ask what kind of shoes they are looking for today.',
        goalVi: 'Chọn mua một đôi giày thể thao đúng cỡ và ưng ý',
        goalEn: 'Find and try on the right pair of sports shoes',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Nói mục đích sử dụng và cỡ giày của bạn',
            titleEn: 'Say what shoes you need and your shoe size',
            criteriaEn: 'The learner explains what kind of shoes they want (e.g. running, walking, training) and states a shoe size.',
          },
          {
            id: 'task-2',
            titleVi: 'Hỏi xem cửa hàng có màu khác để thử không',
            titleEn: 'Ask if another color is available to try on',
            criteriaEn: 'The learner asks about available colors or asks to try on a different color.',
          },
          {
            id: 'task-3',
            titleVi: 'Hỏi về khuyến mãi hoặc chính sách đổi trả',
            titleEn: 'Ask about a discount or the return policy',
            criteriaEn: 'The learner asks whether the shoes are on sale/discounted or asks about the exchange/return policy.',
          },
        ],
      },
      vocabulary: [
        { word: 'running shoes', meaningVi: 'giày chạy bộ', example: 'I am looking for lightweight running shoes.' },
        { word: 'size', meaningVi: 'kích cỡ', example: 'Do you have this pair in size forty?' },
        { word: 'try on', meaningVi: 'đi thử, mặc thử', example: 'Can I try on the black ones?' },
        { word: 'cushioning', meaningVi: 'độ êm đệm', example: 'The cushioning feels very comfortable.' },
        { word: 'on sale', meaningVi: 'đang giảm giá', example: 'Are these sneakers on sale today?' },
        { word: 'exchange', meaningVi: 'đổi sang sản phẩm khác', example: 'Can I exchange them within seven days?' },
      ],
      phrases: [
        { text: 'I am looking for a pair of running shoes in size forty-one.', meaningVi: 'Tôi đang tìm một đôi giày chạy bộ cỡ 41.' },
        { text: 'Do you have this style in white or navy blue?', meaningVi: 'Mẫu này bên mình có màu trắng hay xanh đậm không?' },
        { text: 'Could I try them on to see how they fit?', meaningVi: 'Tôi đi thử xem có vừa chân không được chứ?' },
        { text: 'Are there any weekend discounts on this model?', meaningVi: 'Mẫu này cuối tuần có chương trình giảm giá nào không?' },
        { text: 'What is your return or exchange policy if they do not fit?', meaningVi: 'Chính sách đổi trả của cửa hàng thế nào nếu đi không vừa?' },
      ],
    },
  },
  {
    code: 'roleplay-4',
    title: 'Tại một quán cà phê',
    text: 'Order coffee and a pastry, customize sweetness or milk, and ask about Wi-Fi at a cozy café.',
    difficulty: 1,
    preparation: {
      goal: 'Gọi đồ uống tùy chỉnh độ ngọt/sữa và hỏi tiện ích làm việc tại quán.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-cafe.png',
      roleplay: {
        cefrLevel: 'A1',
        defaultVoice: 'ava',
        situationVi:
          'Buổi sáng, bạn mang laptop đến một quán cà phê ấm cúng gần trường để học bài. Bạn đang đứng ở quầy pha chế và barista vừa hỏi bạn muốn dùng gì.',
        learnerRole: 'A student visiting a cozy café in the morning to study.',
        aiPersona: 'Emma, a friendly barista at Morning Brew Café who makes specialty coffee and fresh pastries.',
        openingInstruction: 'Say good morning warmly from behind the espresso bar and ask what drink or pastry you can get started for the customer.',
        goalVi: 'Gọi đồ uống tùy chỉnh và hỏi thông tin ngồi học tại quán',
        goalEn: 'Customize your café order and ask about study amenities',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Gọi một món đồ uống cùng kích cỡ ly',
            titleEn: 'Order a drink and choose a cup size',
            criteriaEn: 'The learner orders a café drink and specifies a size (small, medium, or large).',
          },
          {
            id: 'task-2',
            titleVi: 'Tùy chỉnh lượng đường, đá hoặc loại sữa',
            titleEn: 'Customize sugar, ice, or milk',
            criteriaEn: 'The learner asks for a customization such as less sugar, less ice, oat milk, or hot/iced.',
          },
          {
            id: 'task-3',
            titleVi: 'Hỏi mật khẩu Wi-Fi hoặc chỗ ngồi có ổ cắm điện',
            titleEn: 'Ask for the Wi-Fi password or a seat with power outlets',
            criteriaEn: 'The learner asks for the café Wi-Fi password or asks where they can sit with a laptop/power outlet.',
          },
        ],
      },
      vocabulary: [
        { word: 'iced latte', meaningVi: 'cà phê sữa đá kiểu Ý', example: 'Can I have a medium iced latte?' },
        { word: 'less sweet', meaningVi: 'ít ngọt hơn', example: 'Could you make it less sweet, please?' },
        { word: 'oat milk', meaningVi: 'sữa yến mạch', example: 'Do you have oat milk?' },
        { word: 'croissant', meaningVi: 'bánh sừng bò', example: 'I would also like a warm croissant.' },
        { word: 'Wi-Fi password', meaningVi: 'mật khẩu Wi-Fi', example: 'What is the Wi-Fi password?' },
        { word: 'power outlet', meaningVi: 'ổ cắm điện', example: 'Is there a table near a power outlet?' },
      ],
      phrases: [
        { text: 'Good morning! Could I get a medium iced latte, please?', meaningVi: 'Chào buổi sáng! Cho mình một ly latte đá cỡ vừa nhé?' },
        { text: 'Please make it with less ice and half sugar.', meaningVi: 'Làm giúp mình ít đá và nửa lượng đường thôi nhé.' },
        { text: 'Could I also get a butter croissant warmed up?', meaningVi: 'Cho mình thêm một bánh sừng bò bơ hâm nóng nhé?' },
        { text: 'By the way, could you tell me the Wi-Fi password?', meaningVi: 'À tiện thể, bạn cho mình xin mật khẩu Wi-Fi được không?' },
        { text: 'Is there a quiet seat with a power outlet for my laptop?', meaningVi: 'Quán có chỗ ngồi yên tĩnh nào gần ổ cắm cho laptop không?' },
      ],
    },
  },
  {
    code: 'roleplay-5',
    title: 'Ngày đầu đến lớp',
    text: 'Break the ice with a classmate on the first day of an English communication course.',
    difficulty: 2,
    preparation: {
      goal: 'Làm quen bạn cùng bàn, trao đổi lịch học và rủ ôn bài chung.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-class.png',
      roleplay: {
        cefrLevel: 'A2',
        defaultVoice: 'brian',
        situationVi:
          'Hôm nay là buổi học đầu tiên của khóa giao tiếp quốc tế ở trường đại học. Bạn đến sớm 5 phút, ngồi cạnh một bạn học mới tên là Liam trước khi giảng viên bước vào lớp.',
        learnerRole: 'A new student arriving early on the first day of class.',
        aiPersona: 'Liam, an approachable university student sitting next to the learner on the first day of class.',
        openingInstruction: 'Smile at the student sitting next to you, say hi, and ask if this seat is for the communication class.',
        goalVi: 'Làm quen với bạn cùng lớp trong ngày đầu nhập học',
        goalEn: 'Make friends with a classmate on the first day',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Giới thiệu bản thân và ngành học hoặc lý do tham gia lớp',
            titleEn: 'Introduce yourself and your major or reason for taking the class',
            criteriaEn: 'The learner introduces themselves and mentions their major, work, or why they joined the class.',
          },
          {
            id: 'task-2',
            titleVi: 'Hỏi bạn cùng bàn về giáo trình hoặc lịch học',
            titleEn: 'Ask your classmate about the textbook or class schedule',
            criteriaEn: 'The learner asks a question about the textbook, teacher, assignments, or class schedule.',
          },
          {
            id: 'task-3',
            titleVi: 'Đề nghị trao đổi liên lạc hoặc học nhóm sau giờ học',
            titleEn: 'Suggest exchanging contacts or studying together',
            criteriaEn: 'The learner suggests studying together, practicing after class, or exchanging contact info.',
          },
        ],
      },
      vocabulary: [
        { word: 'classmate', meaningVi: 'bạn cùng lớp', example: 'Liam is my new classmate.', imageUrl: '/media/learning/v1/images/vocab-student.jpg' },
        { word: 'major', meaningVi: 'chuyên ngành', example: 'My major is business administration.' },
        { word: 'textbook', meaningVi: 'giáo trình', example: 'Did you buy the textbook yet?', imageUrl: '/media/learning/v1/images/vocab-lesson.jpg' },
        { word: 'schedule', meaningVi: 'lịch học', example: 'Our class schedule is Tuesday and Thursday.', imageUrl: '/media/learning/v1/images/vocab-timetable.jpg' },
        { word: 'study group', meaningVi: 'nhóm học tập', example: 'Would you like to form a study group?' },
        { word: 'keep in touch', meaningVi: 'giữ liên lạc', example: 'Let us exchange numbers to keep in touch.' },
      ],
      phrases: [
        { text: 'Hi! Yes, this seat is free. I am Minh, a second-year IT student.', meaningVi: 'Chào bạn! Đúng rồi, ghế này còn trống. Mình là Minh, sinh viên CNTT năm hai.' },
        { text: 'I joined this course to feel more confident when speaking.', meaningVi: 'Mình đăng ký lớp này để tự tin hơn khi giao tiếp.' },
        { text: 'Do you know if we need to bring a printed textbook today?', meaningVi: 'Bạn có biết hôm nay tụi mình cần mang sách in chưa?' },
        { text: 'Would you like to practice together at the library after class?', meaningVi: 'Sau giờ học bạn có muốn ra thư viện luyện nói chung không?' },
      ],
    },
  },
  {
    code: 'roleplay-6',
    title: 'Tiệc sinh nhật tại nhà hàng Thái',
    text: 'Coordinate shared dishes, spice levels, and a birthday cake surprise with the server at a Thai restaurant.',
    difficulty: 3,
    preparation: {
      goal: 'Đặt món ăn chung hợp khẩu vị cả bàn và sắp xếp màn mang bánh sinh nhật bất ngờ.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-birthday.png',
      roleplay: {
        cefrLevel: 'B1',
        defaultVoice: 'ava',
        situationVi:
          'Bạn đang tổ chức bữa tối sinh nhật cho một người bạn thân tại một nhà hàng Thái ấm cúng. Cả nhóm nhờ bạn đại diện gọi món dùng chung và dặn riêng nhân viên về chiếc bánh sinh nhật.',
        learnerRole: 'The host ordering dinner for a group of friends celebrating a birthday at a Thai restaurant.',
        aiPersona: 'Nadia, an attentive server at Lotus Thai Bistro who knows the menu, spice levels, and allergy options.',
        openingInstruction: 'Welcome the table warmly to Lotus Thai Bistro and ask if they are celebrating a special occasion tonight.',
        goalVi: 'Gọi món cho bàn tiệc và dặn chuẩn bị bánh sinh nhật bất ngờ',
        goalEn: 'Order shared dishes and arrange a birthday cake surprise',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Nhờ nhân viên gợi ý món đặc trưng để ăn chung cả bàn',
            titleEn: 'Ask the server to recommend signature dishes to share',
            criteriaEn: 'The learner asks for menu recommendations or orders shared Thai dishes for the group.',
          },
          {
            id: 'task-2',
            titleVi: 'Lưu ý về độ cay hoặc dị ứng thực phẩm của bạn bè',
            titleEn: 'Mention spice level preferences or a food allergy',
            criteriaEn: 'The learner requests a mild/medium spice level or mentions an ingredient allergy (such as peanuts or shellfish).',
          },
          {
            id: 'task-3',
            titleVi: 'Nhờ nhân viên mang bánh sinh nhật ra sau bữa chính',
            titleEn: 'Ask the server to bring out the birthday cake after dinner',
            criteriaEn: 'The learner asks the server to keep or bring out a birthday cake with candles after the main course.',
          },
        ],
      },
      vocabulary: [
        { word: 'signature dish', meaningVi: 'món đặc trưng của quán', example: 'What is your signature dish for sharing?', imageUrl: '/media/learning/v1/images/vocab-dish.jpg' },
        { word: 'mild', meaningVi: 'ít cay, dịu nhẹ', example: 'Could you make the curry mild, please?' },
        { word: 'allergic to', meaningVi: 'dị ứng với', example: 'One of my friends is allergic to peanuts.' },
        { word: 'share', meaningVi: 'dùng chung', example: 'We would like three dishes to share.' },
        { word: 'main course', meaningVi: 'món chính', example: 'Please bring the cake after the main course.' },
        { word: 'light the candles', meaningVi: 'thắp nến', example: 'Could you light the candles for us?' },
      ],
      phrases: [
        { text: 'We are celebrating my friend’s birthday tonight! What dishes do you recommend for sharing?', meaningVi: 'Tối nay bọn mình mừng sinh nhật bạn thân! Quán gợi ý món nào ăn chung ngon nhỉ?' },
        { text: 'Some of us cannot eat very spicy food, so could you make it mild?', meaningVi: 'Vài người trong nhóm không ăn cay giỏi, bạn làm ít cay giúp mình nhé?' },
        { text: 'Also, one person at our table is allergic to peanuts.', meaningVi: 'Ngoài ra, bàn mình có một bạn bị dị ứng đậu phộng.' },
        { text: 'We brought a small birthday cake. Could you bring it out after we finish the main course?', meaningVi: 'Tụi mình có mang theo bánh kem nhỏ. Nhờ bạn mang ra sau khi ăn xong món chính được không?' },
      ],
    },
  },
  {
    code: 'roleplay-7',
    title: 'Nhận phòng khách sạn sớm',
    text: 'Check in early at a city hotel, arrange luggage storage, and ask about breakfast and airport shuttle service.',
    difficulty: 3,
    preparation: {
      goal: 'Xác nhận đặt phòng, nhờ gửi hành lý khi chưa đến giờ nhận phòng và hỏi tiện ích khách sạn.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-hotel.png',
      roleplay: {
        cefrLevel: 'B1',
        defaultVoice: 'ava',
        iconKey: 'hotel',
        situationVi:
          'Chuyến bay hạ cánh sớm nên bạn đến quầy lễ tân khách sạn lúc 10 giờ sáng, trong khi giờ nhận phòng tiêu chuẩn là 14 giờ chiều. Lễ tân vừa mỉm cười chào đón bạn.',
        learnerRole: 'A traveler arriving early at a hotel front desk with a suitcase.',
        aiPersona: 'Clara, a polite and resourceful hotel receptionist at Grand Harbor Hotel.',
        openingInstruction: 'Welcome the guest warmly to Grand Harbor Hotel and ask for the name on their reservation.',
        goalVi: 'Làm thủ tục nhận phòng sớm hoặc gửi hành lý tại quầy lễ tân',
        goalEn: 'Check your reservation, request early check-in or luggage storage, and ask about hotel amenities',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Cung cấp thông tin đặt phòng và hỏi nhận phòng sớm',
            titleEn: 'Give your booking details and ask about early check-in',
            criteriaEn: 'The learner mentions their reservation/booking and asks if they can check in early.',
          },
          {
            id: 'task-2',
            titleVi: 'Nhờ lễ tân giữ hộ hành lý nếu phòng chưa sẵn sàng',
            titleEn: 'Ask to leave your luggage at the front desk',
            criteriaEn: 'The learner asks to store or leave their suitcase/luggage until the room is ready.',
          },
          {
            id: 'task-3',
            titleVi: 'Hỏi giờ phục vụ bữa sáng hoặc xe đưa đón sân bay',
            titleEn: 'Ask about breakfast hours or the airport shuttle',
            criteriaEn: 'The learner asks what time breakfast is served or asks about the hotel shuttle/transport.',
          },
        ],
      },
      vocabulary: [
        { word: 'reservation', meaningVi: 'đặt phòng trước', example: 'I have a reservation under the name Nguyen.' },
        { word: 'early check-in', meaningVi: 'nhận phòng sớm', example: 'Is early check-in available today?' },
        { word: 'store luggage', meaningVi: 'gửi giữ hành lý', example: 'Could you store my luggage until two o’clock?' },
        { word: 'front desk', meaningVi: 'quầy lễ tân', example: 'Please leave your key card at the front desk.' },
        { word: 'breakfast buffet', meaningVi: 'tiệc sáng tự chọn', example: 'What time does the breakfast buffet start?' },
        { word: 'airport shuttle', meaningVi: 'xe đưa đón sân bay', example: 'Does the hotel offer an airport shuttle?' },
      ],
      phrases: [
        { text: 'Good morning! I have a room reservation for two nights, and I arrived a bit early.', meaningVi: 'Chào buổi sáng! Tôi có đặt phòng hai đêm và đến hơi sớm một chút.' },
        { text: 'Would it be possible to check in early if a room is ready?', meaningVi: 'Liệu tôi có thể nhận phòng sớm nếu đã có phòng trống không?' },
        { text: 'If not, could I leave my suitcase here while I explore the city?', meaningVi: 'Nếu chưa được, tôi gửi vali ở đây để đi dạo phố trước được không?' },
        { text: 'Could you also tell me what time breakfast is served tomorrow morning?', meaningVi: 'Bạn cho tôi hỏi thêm sáng mai mấy giờ khách sạn phục vụ bữa sáng nhé?' },
      ],
    },
  },
  {
    code: 'roleplay-8',
    title: 'Khám sức khỏe tại phòng khám',
    text: 'Describe cold and sore throat symptoms to a clinic doctor and ask how to take your medication.',
    difficulty: 3,
    preparation: {
      goal: 'Mô tả triệu chứng rõ ràng, thời gian phát bệnh và hỏi kỹ liều dùng thuốc.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-clinic.png',
      roleplay: {
        cefrLevel: 'B1',
        defaultVoice: 'brian',
        iconKey: 'clinic',
        situationVi:
          'Mấy ngày nay thời tiết thay đổi khiến bạn bị đau họng, sốt nhẹ và mệt mỏi. Bạn đang ngồi trong phòng khám đa khoa quốc tế và bác sĩ vừa mời bạn mô tả tình trạng sức khỏe.',
        learnerRole: 'A patient visiting a medical clinic with a sore throat and mild fever.',
        aiPersona: 'Dr. Carter, a calm, reassuring general practitioner at City Care Clinic.',
        openingInstruction: 'Greet the patient kindly as Dr. Carter and ask what symptoms brought them to the clinic today.',
        goalVi: 'Mô tả triệu chứng cho bác sĩ và hỏi hướng dẫn dùng thuốc',
        goalEn: 'Explain your symptoms clearly and confirm medication instructions',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Mô tả ít nhất hai triệu chứng và thời gian bắt đầu bị',
            titleEn: 'Describe at least two symptoms and how long you have had them',
            criteriaEn: 'The learner describes at least two symptoms (e.g. sore throat, cough, fever, headache, fatigue) and mentions when they started.',
          },
          {
            id: 'task-2',
            titleVi: 'Cho bác sĩ biết bạn có bị dị ứng thuốc hay đã uống thuốc gì chưa',
            titleEn: 'Mention whether you have drug allergies or took any medicine',
            criteriaEn: 'The learner states whether they have any medicine allergies or mentions if they already took any medication.',
          },
          {
            id: 'task-3',
            titleVi: 'Hỏi cách uống thuốc và thời gian cần nghỉ ngơi',
            titleEn: 'Ask how often to take the medicine and how long to rest',
            criteriaEn: 'The learner asks about dosage/frequency of the medicine or how many days they should rest.',
          },
        ],
      },
      vocabulary: [
        { word: 'sore throat', meaningVi: 'đau rát họng', example: 'I have had a sore throat since Tuesday.' },
        { word: 'mild fever', meaningVi: 'sốt nhẹ', example: 'I woke up with a mild fever last night.' },
        { word: 'prescription', meaningVi: 'đơn thuốc', example: 'The doctor wrote a prescription for five days.' },
        { word: 'allergic to', meaningVi: 'dị ứng với', example: 'I am not allergic to any medication.' },
        { word: 'after meals', meaningVi: 'sau bữa ăn', example: 'Should I take these tablets after meals?' },
        { word: 'side effects', meaningVi: 'tác dụng phụ', example: 'Will this medicine make me sleepy or have side effects?' },
      ],
      phrases: [
        { text: 'Hello Doctor, I have had a bad sore throat and a mild fever for two days.', meaningVi: 'Chào bác sĩ, tôi bị đau họng khá nặng và sốt nhẹ suốt hai ngày nay.' },
        { text: 'I have not taken any antibiotics yet, and I have no drug allergies.', meaningVi: 'Tôi chưa uống thuốc kháng sinh nào và không bị dị ứng thuốc.' },
        { text: 'How many times a day should I take this medicine, before or after meals?', meaningVi: 'Thuốc này tôi nên uống mấy lần một ngày, trước hay sau bữa ăn ạ?' },
        { text: 'Should I stay home and rest for a couple of days?', meaningVi: 'Tôi có nên ở nhà nghỉ ngơi một vài ngày không bác sĩ?' },
      ],
    },
  },
  {
    code: 'roleplay-9',
    title: 'Phỏng vấn việc làm quốc tế',
    text: 'Showcase your experience, explain how you overcame a project challenge, and ask about the team in a job interview.',
    difficulty: 4,
    preparation: {
      goal: 'Trình bày điểm mạnh chuyên môn, kể lại cách giải quyết thử thách thực tế và đặt câu hỏi ngược cho nhà tuyển dụng.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-interview.png',
      roleplay: {
        cefrLevel: 'B2',
        defaultVoice: 'ava',
        iconKey: 'interview',
        situationVi:
          'Bạn đang bước vào vòng phỏng vấn trực tiếp bằng tiếng Anh tại một công ty công nghệ đa quốc gia. Quản lý tuyển dụng vừa chào bạn và muốn tìm hiểu sâu hơn về kinh nghiệm làm việc của bạn.',
        learnerRole: 'A motivated job candidate interviewing at an international company.',
        aiPersona: 'Rachel, a thoughtful Hiring Manager looking for proactive problem-solvers and strong communicators.',
        openingInstruction: 'Welcome the candidate warmly to the interview and ask them to briefly introduce their background and interest in the role.',
        goalVi: 'Thuyết phục nhà tuyển dụng qua kinh nghiệm thực tế và câu hỏi chuyên nghiệp',
        goalEn: 'Present your background, share a problem-solving example, and ask about the team',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Giới thiệu kinh nghiệm nổi bật và lý do ứng tuyển vị trí này',
            titleEn: 'Summarize your relevant background and why you applied',
            criteriaEn: 'The learner introduces their skills/experience and explains why they are interested in the role or company.',
          },
          {
            id: 'task-2',
            titleVi: 'Kể về một khó khăn trong dự án/học tập và cách bạn xử lý',
            titleEn: 'Share a project challenge and how you solved it',
            criteriaEn: 'The learner describes a past challenge, tight deadline, or teamwork issue and explains what action they took.',
          },
          {
            id: 'task-3',
            titleVi: 'Đặt một câu hỏi sâu sắc về văn hóa nhóm hoặc kỳ vọng công việc',
            titleEn: 'Ask an insightful question about the team or role expectations',
            criteriaEn: 'The learner asks the interviewer a thoughtful question about team workflow, goals, or onboarding.',
          },
        ],
      },
      vocabulary: [
        { word: 'hands-on experience', meaningVi: 'kinh nghiệm thực chiến', example: 'I have two years of hands-on experience in web development.' },
        { word: 'tight deadline', meaningVi: 'thời hạn gấp rút', example: 'Our team delivered the feature under a tight deadline.' },
        { word: 'collaborate', meaningVi: 'phối hợp làm việc', example: 'I collaborated closely with designers and QA engineers.' },
        { word: 'prioritize', meaningVi: 'sắp xếp thứ tự ưu tiên', example: 'We prioritized the core user flow first.' },
        { word: 'onboarding', meaningVi: 'quá trình hội nhập công việc mới', example: 'What does the onboarding process look like?' },
        { word: 'measure success', meaningVi: 'đánh giá mức độ thành công', example: 'How do you measure success in the first three months?' },
      ],
      phrases: [
        { text: 'Over the past year, I have built user-facing projects and I am excited to grow in an international team.', meaningVi: 'Trong năm qua, tôi đã xây dựng nhiều dự án hướng tới người dùng và rất hào hứng được phát triển trong môi trường quốc tế.' },
        { text: 'When we faced a tight deadline, I broke the work into smaller milestones and communicated daily with my teammates.', meaningVi: 'Khi gặp deadline gấp, tôi đã chia nhỏ công việc theo từng mốc và cập nhật hằng ngày với đồng đội.' },
        { text: 'Could you share what the team’s top priorities are for the next six months?', meaningVi: 'Chị có thể chia sẻ những ưu tiên hàng đầu của nhóm trong sáu tháng tới là gì không?' },
      ],
    },
  },
  {
    code: 'roleplay-10',
    title: 'Đổi chuyến bay bị hoãn ở sân bay',
    text: 'Rebook a missed connecting flight at an international airport desk and negotiate meal or hotel support.',
    difficulty: 4,
    preparation: {
      goal: 'Giải thích việc lỡ chuyến nối tiếp do máy bay trễ, chọn phương án đổi vé tối ưu và yêu cầu hỗ trợ.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-flight.png',
      roleplay: {
        cefrLevel: 'B2',
        defaultVoice: 'brian',
        iconKey: 'flight',
        situationVi:
          'Chuyến bay chặng đầu của bạn bị trễ gần 2 tiếng khiến bạn vừa lỡ chuyến bay nối chuyến quốc tế. Bạn đang đứng tại quầy dịch vụ khách hàng của hãng hàng không để tìm chuyến thay thế sớm nhất.',
        learnerRole: 'A passenger who missed a connecting flight due to an airline delay.',
        aiPersona: 'Marcus, an airline customer service agent at the transit rebooking desk.',
        openingInstruction: 'Greet the passenger at the transfer service desk and ask how you can assist with their flight today.',
        goalVi: 'Đổi sang chuyến bay kế tiếp và xác nhận quyền lợi hành khách',
        goalEn: 'Rebook onto the next available flight and confirm baggage and meal/hotel support',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Giải thích lý do lỡ chuyến nối tiếp và hỏi chuyến bay thay thế sớm nhất',
            titleEn: 'Explain the missed connection and ask for the earliest alternative flight',
            criteriaEn: 'The learner explains their first flight was delayed causing a missed connection and asks about the next available flight.',
          },
          {
            id: 'task-2',
            titleVi: 'Xác nhận hành lý ký gửi sẽ tự động chuyển sang chuyến mới',
            titleEn: 'Confirm whether checked baggage will transfer automatically',
            criteriaEn: 'The learner asks what happens to their checked luggage/baggage on the rebooked flight.',
          },
          {
            id: 'task-3',
            titleVi: 'Đề nghị hỗ trợ phiếu ăn uống hoặc phòng nghỉ trong thời gian chờ',
            titleEn: 'Request a meal voucher or hotel accommodation for the long wait',
            criteriaEn: 'The learner politely asks if the airline provides a meal voucher, lounge access, or hotel support during the layover.',
          },
        ],
      },
      vocabulary: [
        { word: 'connecting flight', meaningVi: 'chuyến bay nối chuyến', example: 'I missed my connecting flight because of the delay.' },
        { word: 'rebook', meaningVi: 'đặt đổi lại vé', example: 'Could you rebook me onto the next flight to London?' },
        { word: 'checked baggage', meaningVi: 'hành lý ký gửi', example: 'Will my checked baggage be transferred automatically?' },
        { word: 'layover', meaningVi: 'thời gian quá cảnh chờ nối chuyến', example: 'That means a six-hour layover at the airport.' },
        { word: 'meal voucher', meaningVi: 'phiếu hỗ trợ ăn uống', example: 'Am I eligible for a meal voucher during the delay?' },
        { word: 'boarding pass', meaningVi: 'thẻ lên máy bay', example: 'Could you print my new boarding pass, please?' },
      ],
      phrases: [
        { text: 'My inbound flight arrived two hours late, so I just missed my connecting flight.', meaningVi: 'Chuyến bay trước của tôi hạ cánh trễ hai tiếng nên tôi vừa lỡ chuyến nối tiếp.' },
        { text: 'What is the earliest flight available to get me to my destination today?', meaningVi: 'Hôm nay có chuyến bay sớm nhất nào đưa tôi tới điểm đến không?' },
        { text: 'Do I need to collect my checked baggage, or will it be transferred to the new flight?', meaningVi: 'Tôi có cần lấy lại hành lý ký gửi không hay hãng sẽ tự chuyển sang chuyến mới?' },
        { text: 'Since the delay was caused by a technical issue, could the airline provide a meal voucher?', meaningVi: 'Vì sự cố trễ chuyến từ phía hãng, bên mình có hỗ trợ phiếu ăn uống trong lúc chờ không?' },
      ],
    },
  },
  {
    code: 'roleplay-11',
    title: 'Thuyết phục quản lý duyệt dự án mới',
    text: 'Pitch a high-impact product improvement to a cautious director, address resource trade-offs, and secure a pilot.',
    difficulty: 5,
    preparation: {
      goal: 'Trình bày luận điểm bằng số liệu, hóa giải lo ngại về nguồn lực và chốt thử nghiệm quy mô nhỏ.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-pitch.png',
      roleplay: {
        cefrLevel: 'C1',
        defaultVoice: 'ava',
        iconKey: 'pitch',
        situationVi:
          'Trong cuộc họp 1-1 hàng quý, bạn muốn đề xuất triển khai tính năng tự động hóa bằng AI giúp giảm tải công việc lặp lại cho đội ngũ. Giám đốc sản phẩm lắng nghe nhưng khá thận trọng về chi phí và tiến độ quý này.',
        learnerRole: 'A proactive team lead pitching an AI workflow initiative to the Product Director.',
        aiPersona: 'Elena, a sharp, data-driven Product Director who values ROI, risk mitigation, and realistic timelines.',
        openingInstruction: 'Open the 1-on-1 meeting as Elena and invite the team lead to walk through the new initiative they wanted to propose.',
        goalVi: 'Bảo vệ đề xuất bằng lập luận thuyết phục và xin duyệt giai đoạn thử nghiệm',
        goalEn: 'Pitch the initiative with clear impact, address resource concerns, and secure a pilot greenlight',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Trình bày vấn đề hiện tại và giá trị đo lường được của giải pháp',
            titleEn: 'Articulate the bottleneck and quantify the expected impact',
            criteriaEn: 'The learner explains the current pain point/bottleneck and states a clear benefit or measurable outcome (time saved, quality, retention, efficiency).',
          },
          {
            id: 'task-2',
            titleVi: 'Phản hồi thuyết phục trước lo ngại về rủi ro hoặc thiếu nhân sự',
            titleEn: 'Address concerns about engineering bandwidth or risk',
            criteriaEn: 'The learner responds constructively to budget, timeline, or risk concerns with a practical mitigation strategy.',
          },
          {
            id: 'task-3',
            titleVi: 'Đề xuất bản thử nghiệm nhỏ (pilot) kèm tiêu chí đánh giá rõ ràng',
            titleEn: 'Propose a low-risk pilot with clear success metrics',
            criteriaEn: 'The learner proposes a scoped pilot/experiment with a timeline or KPI before full rollout.',
          },
        ],
      },
      vocabulary: [
        { word: 'bottleneck', meaningVi: 'điểm nghẽn quy trình', example: 'Manual review has become our biggest bottleneck.' },
        { word: 'bandwidth', meaningVi: 'nguồn lực/thời gian đội ngũ', example: 'We can test this without draining engineering bandwidth.' },
        { word: 'mitigate risk', meaningVi: 'giảm thiểu rủi ro', example: 'A phased rollout will mitigate operational risk.' },
        { word: 'measurable impact', meaningVi: 'tác động đo lường được', example: 'We expect a measurable impact on response time.' },
        { word: 'proof of concept', meaningVi: 'bản thử nghiệm chứng minh tính khả thi', example: 'Let us run a two-week proof of concept first.' },
        { word: 'trade-off', meaningVi: 'sự đánh đổi ưu tiên', example: 'That is a reasonable trade-off for this quarter.' },
      ],
      phrases: [
        { text: 'Right now, our team spends nearly ten hours a week on repetitive triage that could be automated.', meaningVi: 'Hiện tại nhóm mình mất gần mười tiếng mỗi tuần cho khâu phân loại thủ công hoàn toàn có thể tự động hóa.' },
        { text: 'To avoid disrupting our Q3 roadmap, we can scope this as a lightweight two-week pilot.', meaningVi: 'Để không ảnh hưởng lộ trình quý 3, chúng ta có thể giới hạn nó thành bản thử nghiệm gọn nhẹ trong hai tuần.' },
        { text: 'If the pilot cuts turnaround time by thirty percent, we can evaluate scaling it next quarter.', meaningVi: 'Nếu bản thử nghiệm giảm được 30% thời gian xử lý, chúng ta sẽ đánh giá mở rộng vào quý tới.' },
      ],
    },
  },
  {
    code: 'roleplay-12',
    title: 'Đàm phán hợp đồng đối tác chiến lược',
    text: 'Negotiate enterprise licensing terms, push back diplomatically on exclusivity, and structure a win-win SLA.',
    difficulty: 5,
    preparation: {
      goal: 'Đàm phán khéo léo ở cấp độ cao: từ chối điều khoản bất lợi một cách ngoại giao và đề xuất cấu trúc đôi bên cùng có lợi.',
      sceneImageUrl: '/media/learning/v1/images/roleplay-negotiation.png',
      roleplay: {
        cefrLevel: 'C2',
        defaultVoice: 'brian',
        iconKey: 'negotiation',
        situationVi:
          'Bạn đại diện công ty bước vào phiên đàm phán cuối cùng cho hợp đồng đối tác chiến lược trị giá lớn với Phó Chủ tịch phụ trách phát triển kinh doanh khu vực. Đối tác muốn yêu cầu mức chiết khấu sâu kèm điều khoản độc quyền ngành hàng.',
        learnerRole: 'Head of Partnerships negotiating an enterprise agreement with a global partner.',
        aiPersona: 'Victor, a seasoned, diplomatic VP of Business Development negotiating hard for volume discounts and market exclusivity.',
        openingInstruction: 'Greet your counterpart cordially as Victor, express enthusiasm about the partnership, and open the discussion on pricing and exclusivity terms.',
        goalVi: 'Đàm phán điều khoản giá, từ chối độc quyền khéo léo và chốt cam kết hợp tác',
        goalEn: 'Navigate tough contract trade-offs diplomatically and reach a mutually beneficial agreement',
        tasks: [
          {
            id: 'task-1',
            titleVi: 'Từ chối khéo điều khoản độc quyền toàn diện nhưng vẫn giữ thiện chí',
            titleEn: 'Push back diplomatically on blanket exclusivity while preserving goodwill',
            criteriaEn: 'The learner declines or narrows full exclusivity using diplomatic, professional language without harming rapport.',
          },
          {
            id: 'task-2',
            titleVi: 'Đề xuất cơ chế chiết khấu gắn liền với cam kết sản lượng hoặc thời hạn hợp đồng',
            titleEn: 'Link pricing concessions to volume milestones or multi-year commitment',
            criteriaEn: 'The learner proposes conditional pricing/discounts tied to volume tiers, contract length, or concrete commitments.',
          },
          {
            id: 'task-3',
            titleVi: 'Chốt các điều khoản cam kết chất lượng dịch vụ (SLA) và bước ký kết tiếp theo',
            titleEn: 'Align on SLA guarantees and summarize next steps toward signing',
            criteriaEn: 'The learner addresses service-level/support guarantees or summarizes agreed terms and next steps to finalize the contract.',
          },
        ],
      },
      vocabulary: [
        { word: 'exclusivity clause', meaningVi: 'điều khoản độc quyền', example: 'A blanket exclusivity clause would be difficult for our board to approve.' },
        { word: 'tiered pricing', meaningVi: 'cơ chế giá theo bậc sản lượng', example: 'We can offer tiered pricing as adoption scales.' },
        { word: 'reciprocity', meaningVi: 'nguyên tắc có đi có lại', example: 'In the spirit of reciprocity, let us tie the discount to a two-year term.' },
        { word: 'non-starter', meaningVi: 'điều kiện không thể chấp nhận ngay từ đầu', example: 'Unconditional exclusivity is a non-starter, but we have flexibility elsewhere.' },
        { word: 'service-level agreement', meaningVi: 'cam kết mức chất lượng dịch vụ (SLA)', example: 'We guarantee a 99.9% uptime service-level agreement.' },
        { word: 'mutually beneficial', meaningVi: 'đôi bên cùng có lợi', example: 'This structure keeps the partnership mutually beneficial.' },
      ],
      phrases: [
        { text: 'While we cannot commit to blanket exclusivity at this stage, we could explore a six-month preferred-partner window.', meaningVi: 'Dù hiện tại chúng tôi chưa thể cam kết độc quyền toàn diện, hai bên có thể cân nhắc cơ chế đối tác ưu tiên trong sáu tháng.' },
        { text: 'We would be happy to extend a fifteen percent discount if we structure this as a two-year agreement with clear volume milestones.', meaningVi: 'Chúng tôi sẵn sàng áp dụng mức chiết khấu 15% nếu cấu trúc hợp đồng trong hai năm kèm các mốc sản lượng rõ ràng.' },
        { text: 'Let us have our legal teams incorporate the revised SLA and circulate the final draft by Friday.', meaningVi: 'Hãy để bộ phận pháp chế hai bên cập nhật SLA mới và gửi bản dự thảo cuối trước thứ Sáu nhé.' },
      ],
    },
  },
];

export function conversationPreparation(code: string) {
  const roleplayItem = roleplayScenarios.find((entry) => entry.code === code);
  if (roleplayItem || code.startsWith('roleplay-')) {
    return {
      version: 1,
      goal: roleplayItem?.preparation.goal ?? 'Giao tiếp tự nhiên đúng vai và hoàn thành 3 nhiệm vụ.',
      sceneImageUrl: roleplayItem?.preparation.sceneImageUrl ?? '/media/learning/v1/images/roleplay-custom.png',
      vocabulary: roleplayItem?.preparation.vocabulary ?? [],
      phrases: roleplayItem?.preparation.phrases ?? [],
      ...(roleplayItem ? { roleplay: roleplayItem.preparation.roleplay } : {}),
      helpPhrases: [
        { text: 'Could you repeat that, please?', meaningVi: 'Bạn có thể nhắc lại được không?' },
        { text: 'Could you speak a little more slowly?', meaningVi: 'Bạn có thể nói chậm hơn một chút không?' },
        { text: 'How can I say that naturally in English?', meaningVi: 'Mình nên diễn đạt ý đó bằng tiếng Anh như thế nào?' },
      ],
      tips: [
        'Lắng nghe câu mở đầu của nhân vật AI để phản hồi tự nhiên đúng ngữ cảnh.',
        'Chủ động lồng ghép 3 nhiệm vụ vào cuộc trò chuyện trước khi hết 3 phút.',
        'Mở nhanh phần Hỗ trợ bất cứ lúc nào nếu bạn cần gợi ý từ vựng và mẫu câu.',
      ],
    };
  }
  const topic = conversationPreparations[code];
  return {
    version: 1,
    ...topic,
    vocabulary: topic?.vocabulary ?? [],
    phrases: topic?.phrases ?? [],
    helpPhrases: [
      { text: 'Could you repeat that, please?', meaningVi: 'Bạn có thể nhắc lại được không?' },
      { text: 'Could you speak more slowly, please?', meaningVi: 'Bạn có thể nói chậm hơn được không?' },
      { text: 'Could you explain that in Vietnamese?', meaningVi: 'Bạn có thể giải thích điều đó bằng tiếng Việt không?' },
    ],
    tips: [
      'Trả lời bằng một câu đầy đủ, rồi thêm một lý do hoặc ví dụ ngắn.',
      'Đổi tên, địa điểm hoặc thời gian trong câu mẫu để câu trả lời đúng với bạn.',
      'Chạm nút dịch dưới lời AI khi cần hỗ trợ. Kết thúc hội thoại để chấm điểm.',
    ],
  };
}
