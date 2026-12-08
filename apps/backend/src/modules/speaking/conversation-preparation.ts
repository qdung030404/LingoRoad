import { roleplayScenarios } from './roleplay-scenarios.data';
export { roleplayScenarios };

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
