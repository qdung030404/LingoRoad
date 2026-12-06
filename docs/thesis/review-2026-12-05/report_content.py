"""Nội dung bản thảo đối chiếu ngày 05/12/2026. Không sửa các bản thảo cũ."""
from pathlib import Path
import json

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parents[2]

TITLE = 'XÂY DỰNG ỨNG DỤNG DI ĐỘNG HỌC TIẾNG ANH CÁ NHÂN HÓA DỰA TRÊN MÔ HÌNH THỬ NGHIỆM THÍCH ỨNG COMPUTERIZED ADAPTIVE TESTING VÀ DEEP KNOWLEDGE TRACING'
STUDENTS = [('N22DCPT035','Trần Quang Hùng'),('N22DCPT011','Vũ Hoàng Quang Dũng'),('N22DCPT076','Kiều Anh Quân')]
def p(t): return {'type':'p','text':t}
def h(n,t): return {'type':'h2','number':n,'title':t}
def sub(n,t): return {'type':'h3','number':n,'title':t}
def tab(n,title,headers,rows,widths=None,source='Nguồn: Nhóm thực hiện tổng hợp từ mã nguồn [TV3].'):
    return dict(type='table',number=n,caption=title,headers=headers,rows=rows,widths=widths,source=source)
def fig(n,asset,caption,width=15.0,source='Nguồn: Tài nguyên minh họa đã lưu trong docs/thesis/assets [TV3].'):
    return dict(type='figure',number=n,asset=asset,caption=caption,width=width,source=source)
def eq(n,t): return dict(type='formula',number=n,text=t)
def sec(title,blocks,header=None): return dict(title=title,blocks=blocks,header=header or title.capitalize())

INTRO=sec('MỞ ĐẦU',[
p('Người tự học tiếng Anh có nền tảng, mục tiêu và quỹ thời gian khác nhau. Việc sử dụng cùng một chuỗi bài học cho mọi người có thể tạo ra nội dung quá dễ hoặc quá khó. Đề tài LingoRoad giải quyết bài toán tổ chức quá trình tự học trên thiết bị di động, từ đánh giá đầu vào, lựa chọn bài học đến luyện tập và theo dõi tiến độ. Tên đề tài và thông tin nhóm được kế thừa từ báo cáo tiến độ đợt 2 do nhóm cung cấp [TV1].'),
p('Đồ án kết hợp hai hướng nghiên cứu có vai trò khác nhau. Kiểm tra thích ứng trên máy tính (Computerized Adaptive Testing, CAT) sử dụng lý thuyết đáp ứng câu hỏi (Item Response Theory, IRT) để chọn câu hỏi và ước lượng năng lực ban đầu. Theo dõi tri thức sâu (Deep Knowledge Tracing, DKT) nghiên cứu dự đoán kết quả học tập từ chuỗi tương tác. Trong hiện trạng mã nguồn, CAT đã có tuyến phục vụ nghiệp vụ; các mô hình học sâu được nghiên cứu đối chiếu, còn lộ trình hiện hành sử dụng chính sách adaptive-v3. Báo cáo phân biệt rõ các mức độ tích hợp này [TV3].'),
p('Phạm vi sản phẩm gồm ứng dụng Flutter cho học viên, máy chủ NestJS, cơ sở dữ liệu PostgreSQL, dịch vụ FastAPI cho thuật toán và AI, cùng cổng web Next.js. Các hoạt động chính bao gồm học Đọc, Nghe, Ngữ pháp, Từ vựng; luyện Nói và Viết; hội thoại với AI; quản lý kế hoạch ngày và tiến độ. Đánh giá thăng bậc CEFR là một quy trình riêng, tránh đồng nhất việc hoàn thành bài học với năng lực ngoại ngữ đã được kiểm chứng.'),
p('Phương pháp thực hiện gồm nghiên cứu tài liệu nền tảng, phân tích yêu cầu, thiết kế dữ liệu và trạng thái nghiệp vụ, cài đặt tăng dần, kiểm thử và đối chiếu bằng chứng. Mốc khảo sát là ngày 05/12/2026, mã HEAD eec1ea6 và phiên bản trong pubspec.yaml là 1.0.8+4012. Thư mục làm việc còn có thay đổi chưa commit; vì vậy ảnh chụp mã nguồn được hiểu là HEAD cộng trạng thái cục bộ, không được xem là một bản phát hành đồng nhất đã nghiệm thu.'),
p('Báo cáo gồm sáu chương: tổng quan đề tài; cơ sở lý thuyết và thuật toán; phân tích yêu cầu; thiết kế hệ thống; triển khai; kiểm thử và đánh giá. Phần kết luận trình bày kết quả, hạn chế và hướng phát triển. Tài liệu tham khảo và phụ lục cho phép truy lại nguồn số liệu, vị trí mã nguồn và các nội dung cần hoàn thiện trước khi nộp quyển. Quy cách trình bày áp dụng theo Phụ lục 3 của Quyết định 449/QĐ-HV do người dùng cung cấp [TV2].')])

ASSIGN=sec('BẢNG PHÂN CÔNG NHIỆM VỤ NHÓM THỰC HIỆN',[
p('Bảng sau kế thừa vai trò trong báo cáo tiến độ đợt 2 [TV1]. Phân công ở giai đoạn hoàn thiện cần được các thành viên rà soát và xác nhận; báo cáo không tự quy đổi số commit thành tỷ lệ đóng góp hoặc điểm đánh giá cá nhân.'),
tab('0.1','Phân công nhiệm vụ theo tài liệu nhóm',['Thành viên','Phạm vi phụ trách','Đầu ra đối chiếu'],[
['Trần Quang Hùng\nN22DCPT035','Nền tảng học thích ứng, KT/DKT; dữ liệu chuỗi, tối ưu lộ trình và tích hợp hệ thống.','Cơ sở lý thuyết, đánh giá; pipeline KT; tích hợp Flutter, Đọc/Nghe, chính sách thích ứng, thời gian học và hội thoại AI.'],
['Vũ Hoàng Quang Dũng\nN22DCPT011','IRT/CAT; dịch vụ AI/ML, chấm Viết, LLM đa nhà cung cấp; ma trận CEFR và Web Landing.','CAT/EAP; Google Sign-In; AI/ML; ma trận CEFR; Web Simulator CAT/FSRS; dashboard và từ vựng.'],
['Kiều Anh Quân\nN22DCPT076','Thiết kế giao diện, luồng trải nghiệm trên Figma; kiến trúc, cơ sở dữ liệu và kiểm thử.','Thiết kế LingoRoad2; điều hướng năm thẻ; màn học, luyện tập, tiến độ và ôn từ; tổng hợp kiến trúc, dữ liệu và kịch bản trình diễn.'],
['Cả nhóm D29','Phân tích yêu cầu; kiểm tra chéo; tài liệu và kiểm thử.','Báo cáo, rà soát số liệu, kịch bản trình diễn và chuẩn bị bảo vệ.']],[25,37,38],source='Nguồn: Bảng phân công nhiệm vụ trong báo cáo tiến độ đợt 2 [TV1].'),
p('Giảng viên hướng dẫn: Nguyễn Văn Sáu. Lớp: D22CQPTUD01-N (theo chân trang của tài liệu nguồn). Việc xác nhận khối lượng hoàn thành và phân công cuối cùng được thực hiện trên bản có chữ ký của nhóm.')])

CH1=sec('CHƯƠNG 1: TỔNG QUAN ĐỀ TÀI',[
h('1.1','Bối cảnh và vấn đề nghiên cứu'),
p('Trong tự học ngoại ngữ, một mức trình độ tổng hợp chưa diễn tả đầy đủ điểm mạnh và điểm yếu. Hai người cùng ở bậc A2 có thể khác nhau đáng kể về khả năng nghe chi tiết, đọc tìm thông tin, sử dụng ngữ pháp hoặc diễn đạt bằng văn bản. Hệ thống học tập cần lưu cả kết quả đánh giá và lịch sử tương tác để lựa chọn nội dung phù hợp, thay vì chỉ sắp xếp bài theo số thứ tự.'),
p('LingoRoad đặt trọng tâm vào một chu trình có thể quan sát và giải thích: người học đăng nhập, làm đánh giá đầu vào, nhận kế hoạch theo mục tiêu và thời gian, hoàn thành bài học hoặc luyện tập, nhận phản hồi rồi xem tiến độ. Mỗi quyết định tự động phải có dữ liệu đầu vào và điều kiện áp dụng rõ ràng. Chẳng hạn, điểm một bài đọc đã xem đáp án không nên được sử dụng như bằng chứng độc lập để tăng độ khó [TV3].'),
p('Về nghiên cứu, vấn đề nằm ở khoảng cách giữa mô hình học máy và dữ liệu thực của sản phẩm. Một mô hình đạt AUC tốt trên EdNet chưa thể dùng trực tiếp cho câu hỏi nội bộ có định danh và phân phối khác. Vì vậy, đồ án đồng thời nghiên cứu khả năng dự đoán của mô hình chuỗi và xây dựng lớp thu thập dữ liệu, điều phối theo quy tắc để vận hành trong giai đoạn thiếu dữ liệu.'),
h('1.2','Mục tiêu và câu hỏi nghiên cứu'),
p('Mục tiêu tổng quát là xây dựng hệ thống học tiếng Anh cá nhân hóa trên di động, có đánh giá thích ứng, quá trình học đa kỹ năng và dữ liệu tiến độ nhất quán; đồng thời nghiên cứu DKT cùng các mô hình đối chiếu để chuẩn bị cho cá nhân hóa bằng dữ liệu chuỗi. Phạm vi công bố kết quả được giới hạn bởi bằng chứng mã nguồn, kiểm thử và báo cáo thực nghiệm hiện có.'),
tab('1.1','Mục tiêu và phương pháp kiểm chứng',['Mã','Mục tiêu','Cách kiểm chứng'],[
['MT01','Tài khoản, hồ sơ và phân quyền dữ liệu.','Đối chiếu auth/security, ràng buộc quyền sở hữu và các kịch bản tài khoản.'],
['MT02','Đánh giá đầu vào CAT theo IRT 3PL/EAP.','Đối chiếu thuật toán Python, lớp dự phòng TypeScript và kết quả mô phỏng.'],
['MT03','Nghiên cứu DKT, DKVMN, SAINT+.','Đối chiếu mã mô hình, cách chia dữ liệu, AUC lưu trong báo cáo và trạng thái manifest.'],
['MT04','Lộ trình, bài học và tiến độ.','Kiểm tra adaptive-v3, bằng chứng tăng/giảm bậc, lịch sử và thời gian hoạt động.'],
['MT05','Luyện tập và phản hồi AI.','Đối chiếu các luồng Nói/Viết, trạng thái lỗi và cơ chế lưu kết quả.'],
['MT06','Quản trị, đóng gói và kiểm chứng.','Đối chiếu CMS, kiểm định học liệu, cấu hình CI/CD và các ca kiểm thử được chạy.']],[12,44,44]),
p('Các câu hỏi nghiên cứu gồm: CAT lựa chọn câu hỏi như thế nào và khác bài cố định ở điểm nào; mô hình KT nào có kết quả tốt hơn trong cùng thiết lập báo cáo; cần điều kiện gì để tích hợp KT vào học liệu nội bộ; và làm thế nào để ghi nhận kết quả, thời lượng học mà không cộng trùng khi gửi lại hoặc dùng nhiều thiết bị.'),
h('1.3','Đối tượng và phạm vi'),
p('Đối tượng nghiên cứu gồm mô hình ước lượng năng lực, dữ liệu tương tác học tập theo thời gian, chính sách lựa chọn nội dung, trạng thái các phiên kiểm tra/luyện tập và kiến trúc ứng dụng di động kết nối dịch vụ AI. Đối tượng sử dụng chính là người tự học tiếng Anh; quản trị viên phụ trách nội dung và vận hành.'),
p('Về sản phẩm, báo cáo khảo sát mã nguồn mobile, backend, ML và web trong kho LingoRoad. Android là nền tảng có tài liệu minh họa; khả năng đa nền tảng của Flutter không được coi là bằng chứng đã nghiệm thu iOS. Các điểm AI, xếp bậc và gợi ý được xem là công cụ hỗ trợ học tập, chưa có bằng chứng tương đương chứng chỉ hoặc đánh giá chuẩn hóa độc lập.'),
p('Phạm vi đánh giá gồm kết quả thực nghiệm đã lưu, đọc mã nguồn và một lượt kiểm tra chọn lọc ngày 05/12/2026. Báo cáo không bổ sung số người dùng thực, mức tăng điểm học tập, độ trễ hay chi phí vận hành nếu chưa có dữ liệu đo. Phần nội dung và giao diện đang sửa cục bộ cần được đóng băng phiên bản trước đợt nghiệm thu cuối.'),
h('1.4','Phương pháp thực hiện và đóng góp'),
p('Quy trình thực hiện bắt đầu từ đặc tả yêu cầu, phân tách mô-đun và thiết kế dữ liệu. Khi cài đặt, nhóm tổ chức các luồng có trạng thái rõ ràng, kiểm tra quyền sở hữu tại máy chủ và lưu dấu phiên bản để xử lý cập nhật đồng thời. Những phần cần AI được tách qua dịch vụ ML nhằm quản lý lỗi, cấu hình và mô hình độc lập với giao diện.'),
p('Đóng góp kỹ thuật của đồ án nằm ở việc nối đánh giá thích ứng với một quy trình học có dữ liệu bền vững: CAT cung cấp điểm khởi đầu; chính sách thích ứng sử dụng kết quả hợp lệ để chọn bài; các hoạt động học và luyện tập tạo lịch sử; tiến độ tổng hợp phản ánh các hoạt động đó. Nhánh KT cung cấp kết quả nghiên cứu và kiến trúc suy luận, đồng thời giữ rõ giới hạn triển khai khi chưa có dữ liệu nội bộ thích hợp.'),
h('1.5','Tổng kết chương'),
p('Chương 1 xác định mục tiêu cá nhân hóa, phạm vi phần mềm và giới hạn bằng chứng. Chương 2 trình bày thuật toán được sử dụng, phân biệt ước lượng đầu vào CAT, dự đoán chuỗi KT và chính sách điều phối bài học đang có trong mã nguồn.')],header='Chương 1: Tổng quan đề tài')

CH2=sec('CHƯƠNG 2: CƠ SỞ LÝ THUYẾT VÀ THUẬT TOÁN',[
h('2.1','Học tập thích ứng và khung CEFR'),
p('Học tập thích ứng là quá trình điều chỉnh nội dung hoặc mức độ khó dựa trên thông tin về người học. Trong đồ án, thông tin này gồm kết quả đầu vào, mức luyện từng kỹ năng, lịch sử bài đã làm, lỗi thường gặp và ngân sách thời gian. Cần phân biệt lựa chọn bài để luyện với kết luận về năng lực: bài được đề xuất là một quyết định của hệ thống, còn mức độ thành thạo phải được hỗ trợ bằng kết quả phù hợp [TV1; TV3].'),
p('Khung tham chiếu trình độ ngôn ngữ chung châu Âu (Common European Framework of Reference for Languages, CEFR) mô tả khả năng sử dụng ngôn ngữ qua các bậc và mô tả hành vi. LingoRoad dùng nhãn A1, A2, B1, B2, C1, C2 để tổ chức nội dung và hiển thị tiến trình. Đây là cách vận dụng của sản phẩm; các ngưỡng điểm do nhóm lựa chọn không tự trở thành ngưỡng đo lường được CEFR chứng nhận [EN1; TV3].'),
h('2.2','IRT ba tham số và ước lượng EAP'),
p('IRT biểu diễn xác suất trả lời đúng theo năng lực tiềm ẩn và đặc tính câu hỏi. Cài đặt trong irt.py sử dụng mô hình logistic ba tham số. Với câu hỏi i, a_i là độ phân biệt, b_i là độ khó và c_i là mức sàn xác suất; theta biểu diễn năng lực. Công thức (2.1) được đối chiếu trực tiếp với mã Python và lớp InProcessCatFallback của máy chủ [TV3].'),
eq('2.1','P_i(θ) = c_i + (1 − c_i) / (1 + exp(−a_i(θ − b_i)))'),
p('Khi năng lực tăng, xác suất trả lời đúng tăng nếu a_i dương. Tham số b_i dịch chuyển vùng chuyển tiếp của đường cong, a_i điều khiển độ dốc, còn c_i thể hiện tiệm cận dưới. Với câu hỏi trắc nghiệm, lựa chọn c gần xác suất đoán đúng là một giả định khởi tạo; cần dữ liệu người làm bài để đánh giá hoặc hiệu chỉnh tham số. Hiện trạng seed tham số không đủ chứng minh câu hỏi đã được hiệu chuẩn tâm trắc.'),
fig('2.1','fig_2_1_irt_3pl.png','Minh họa đường cong IRT 3PL với các độ khó khác nhau'),
p('Hệ thống ước lượng năng lực bằng kỳ vọng hậu nghiệm (Expected A Posteriori, EAP). Với lịch sử H gồm tham số câu hỏi và kết quả đúng/sai, xác suất tiên nghiệm được nhân với hợp lý của các câu đã trả lời rồi chuẩn hóa. Mã hiện tại sử dụng 161 điểm trên đoạn [-4; 4] với bước 0,05 và tiên nghiệm tỷ lệ với exp(−θ²/2) [TV3].'),
eq('2.2','w_k ∝ exp(−θ_k²/2) ∏_j P_j(θ_k)^{r_j}(1 − P_j(θ_k))^{1−r_j}'),
eq('2.3','π_k = w_k / ∑_l w_l;    θ̂ = ∑_k θ_k π_k'),
eq('2.4','SE = √(∑_k (θ_k − θ̂)² π_k)'),
p('Ở đây r_j bằng 1 nếu trả lời đúng và bằng 0 nếu trả lời sai; π_k là xác suất hậu nghiệm trên lưới; SE thể hiện mức phân tán hậu nghiệm. EAP tạo được ước lượng khi lịch sử còn ngắn, song kết quả vẫn phụ thuộc tiên nghiệm, mô hình câu hỏi và ngân hàng ứng viên. Không nên suy diễn một ước lượng có SE nhỏ thành độ chính xác đã được xác nhận ngoài mẫu.'),
h('2.3','Lựa chọn câu hỏi thích ứng CAT'),
p('Một vòng CAT gồm khởi tạo năng lực, xác định tập câu hỏi hợp lệ, chọn câu tiếp theo, nhận phản hồi, cập nhật ước lượng và kiểm tra điều kiện dừng. Trong LingoRoad, tiêu chí chọn câu là cực đại hóa thông tin Fisher tại ước lượng hiện thời. Cài đặt cat.py sử dụng đầu ra của bộ ước lượng để xếp hạng ứng viên [TV3].'),
eq('2.5','I_i(θ) = a_i² [(P_i(θ) − c_i)/(1 − c_i)]² [(1 − P_i(θ))/P_i(θ)]'),
eq('2.6','i* = argmax_{i ∈ C_chưa_làm} I_i(θ̂)'),
fig('2.2','fig_2_2_cat_loop.png','Chu trình chọn câu, cập nhật năng lực và kiểm tra điều kiện dừng CAT'),
p('Câu hỏi rất dễ hoặc rất khó so với năng lực hiện tại có thể cung cấp ít thông tin hơn câu phù hợp. Tuy nhiên, tối đa thông tin là một tiêu chí kỹ thuật; hệ thống còn phải tuân thủ dạng bài, độ phủ kỹ năng, nội dung đã gặp và khả năng phục vụ tệp nghe. Khi ngân hàng nhỏ, lợi ích kỳ vọng của CAT có thể bị giới hạn bởi số lượng và chất lượng ứng viên.'),
p('Cần tách cấu hình phiên sản phẩm và cấu hình mô phỏng. Báo cáo mô phỏng trong kho ghi ngân hàng 312 câu và trung bình 30 câu; điều này không có nghĩa Placement trên ứng dụng cũng sử dụng cùng ngân hàng và độ dài. Hàm mô phỏng hiện tại còn có tiêu chí dừng theo SE, vì vậy muốn tái lập kết quả phải lưu đúng ngân hàng, seed và phiên bản tham số [TV3].'),
h('2.4','Bài toán Knowledge Tracing và DKT'),
p('Knowledge Tracing (KT) nghiên cứu sự thay đổi tri thức qua chuỗi tương tác và dự đoán kết quả của một tương tác tiếp theo. DKT sử dụng mạng nơ-ron hồi quy để biểu diễn lịch sử dưới dạng trạng thái ẩn; đây là nền tảng nghiên cứu do Piech và cộng sự trình bày [EN2]. Trong đồ án, bài toán được khảo sát qua dữ liệu câu hỏi, kết quả và đặc trưng thời gian.'),
p('Cài đặt DKTLstm của LingoRoad nhúng riêng định danh câu hỏi và phản hồi. Ở bước t, khối LSTM nhận câu hỏi và phản hồi của bước trước; đầu ra sau đó được kết hợp với nhúng của câu hỏi đang cần dự đoán. Cách dịch phản hồi một bước giúp ngăn việc sử dụng trực tiếp nhãn hiện tại làm đầu vào [TV3].'),
eq('2.7','h_t = LSTM(E_q(q_{t−1}) + E_r(r_{t−1}), h_{t−1})'),
eq('2.8','p̂_t = sigmoid(MLP([h_t; E_q(q_t)]))'),
fig('2.3','fig_2_3_dkt_lstm.png','Cấu trúc DKTLstm có điều kiện trong mã nguồn LingoRoad'),
p('Đầu chuỗi sử dụng mã START thay cho phản hồi chưa tồn tại. Các vị trí đệm phải được loại khỏi hàm mất mát và phép tính chỉ số. Khi thiết kế kiểm thử chống rò rỉ nhãn, có thể giữ nguyên lịch sử trước t và thay đổi nhãn tại t hoặc sau t; xác suất tại t không được phụ thuộc các nhãn chưa quan sát. Đây là kiểm chứng tính nhân quả của cài đặt, không thay thế đánh giá chất lượng dự đoán.'),
h('2.5','Các mô hình đối chiếu và dữ liệu thực nghiệm'),
p('DKVMN tách bộ nhớ khóa biểu diễn khái niệm và bộ nhớ giá trị biểu diễn trạng thái tri thức thay đổi theo thời gian [EN3]. SAINT+ dùng kiến trúc Transformer với thông tin bài tập, phản hồi và các đặc trưng thời gian làm bài, khoảng cách giữa tương tác [EN4]. Trong nghiên cứu của LingoRoad, hai kiến trúc này được đối chiếu với DKT; số đo trong báo cáo nội bộ được phân tích ở Chương 6.'),
tab('2.1','Vai trò các phương pháp trong đồ án',['Phương pháp','Thông tin đầu vào','Vai trò và giới hạn'],[
['CAT 3PL/EAP','Tham số IRT, lịch sử đúng/sai trong phiên.','Chọn câu đánh giá; chất lượng phụ thuộc ngân hàng và hiệu chuẩn.'],
['DKT','Chuỗi câu hỏi và phản hồi trước đó.','Mô hình nghiên cứu dự đoán kết quả; cần dữ liệu cùng miền.'],
['DKVMN','Chuỗi tương tác và bộ nhớ khái niệm.','Mô hình đối chiếu; không đồng nhất ô nhớ với kỹ năng ngôn ngữ đã gán nhãn.'],
['SAINT+','Bài tập, phản hồi, elapsed và lag.','Ứng viên nghiên cứu; manifest hiện ghi shadow-blocked.'],
['adaptive-v3','CEFR, kết quả hợp lệ, bài đã làm và thời gian mục tiêu.','Chính sách điều phối hiện hành, có thể giải thích bằng quy tắc.']],[23,34,43]),
p('EdNet là bộ dữ liệu tương tác học tập được công bố để phục vụ nghiên cứu [EN5]. Báo cáo nội bộ của dự án ghi việc sử dụng tập con KT1 gồm 60.000 người học và 7.504.848 tương tác, chia theo người học với tỷ lệ 80/10/10. Các con số này là mô tả trong tệp kt_results.md; lượt nghiên cứu hiện tại không truy xuất dữ liệu gốc hoặc tái huấn luyện để xác nhận lại toàn bộ quá trình [TV3].'),
p('Ba giới hạn cần được kiểm soát là khởi động lạnh, khác biệt mã câu hỏi và khác biệt phân phối dữ liệu. Người học mới chưa có chuỗi dài; câu hỏi EdNet không có ánh xạ sẵn sang câu nội bộ; kết quả dự đoán đúng/sai trên bộ luyện thi không trực tiếp chứng minh cải thiện bốn kỹ năng. Do đó, điểm cuối suy luận và báo cáo AUC chỉ là hai thành phần của một quy trình tích hợp còn cần thẩm định.'),
h('2.6','Chính sách học hiện hành, đồ thị tiên quyết và ôn từ'),
p('Chính sách adaptive-v3 lựa chọn hoạt động dựa trên mục tiêu và bằng chứng có sẵn. Riêng mức luyện Đọc được điều chỉnh bằng hai bài khác nhau thỏa điều kiện đánh giá; các ngưỡng và kiểm tra học liệu đích nằm trong skill-level.policy.ts. Đây là quyết định theo quy tắc, không phải đầu ra DKT [TV3].'),
p('Ngữ pháp có hai quan hệ khác nhau: cây cha-con dùng tổ chức danh mục và đồ thị tiên quyết dùng biểu diễn kiến thức nên học trước. Đồ thị có hướng không chu trình (Directed Acyclic Graph, DAG) tránh yêu cầu học A trước B đồng thời học B trước A. Kiểm tra chu trình khi biên tập là một điều kiện nhất quán của học liệu, chưa đủ bảo đảm thứ tự sư phạm tối ưu.'),
p('Bộ mô phỏng web có minh họa thuật toán ôn tập FSRS. Luồng từ vựng backend/mobile hiện được đối chiếu qua VocabularyReviewService: từ được xếp theo lần xuất hiện và lần ôn trước; đánh giá EASY chuyển sang REMEMBERED, các mức còn lại giữ NEEDS_REVIEW; kết quả được đồng bộ theo lô. Vì vậy, báo cáo không mô tả mobile như đã triển khai đầy đủ bộ lập lịch FSRS chỉ từ việc simulator tồn tại [TV3].'),
h('2.7','AI hỗ trợ Nói và Viết'),
p('Đánh giá phát âm tự động có thể cung cấp phản hồi về độ chính xác và độ trôi chảy theo dịch vụ sử dụng [W4]. LingoRoad còn tổ chức phản hồi nội dung và tiêu chí viết qua lớp AI/ML. Cần phân biệt điểm phát âm, mức hoàn thành yêu cầu và chất lượng diễn đạt; ghép chúng thành điểm tổng là lựa chọn thiết kế của ứng dụng, cần đối chiếu với người chấm khi đánh giá độ tin cậy.'),
p('Với phản hồi sinh bởi mô hình ngôn ngữ lớn (Large Language Model, LLM), dữ liệu người học và đề bài phải được coi là nội dung đầu vào, không được nâng thành chỉ dẫn hệ thống. Câu giải thích cần bám văn bản hoặc tiêu chí được giao; khi nhà cung cấp lỗi, trạng thái lỗi cần được lưu rõ thay vì diễn giải thành năng lực bằng không. Các nguyên tắc này được áp dụng ở mức luồng nghiệp vụ và kiểm thử, còn độ phù hợp sư phạm cần nghiên cứu bổ sung.'),
h('2.8','Tổng kết chương'),
p('CAT giải quyết đánh giá trong phiên; KT nghiên cứu dự đoán theo chuỗi; adaptive-v3 điều phối hoạt động trong sản phẩm hiện tại. Sự phân biệt này là cơ sở để phân tích yêu cầu và đánh giá kết quả mà không suy rộng từ một thuật toán hoặc bài kiểm thử riêng lẻ.')],header='Chương 2: Cơ sở lý thuyết')

CH3=sec('CHƯƠNG 3: PHÂN TÍCH YÊU CẦU HỆ THỐNG',[
h('3.1','Tác nhân và nghiệp vụ'),
p('Các yêu cầu được tái dựng từ luồng sản phẩm, mã nguồn và báo cáo tiến độ; đây không phải kết quả một khảo sát định lượng với người dùng. Hệ thống có học viên đã đăng nhập, khách xem thử, quản trị viên và các dịch vụ ngoài. Dịch vụ xác thực, dịch vụ AI và lưu trữ là tác nhân kỹ thuật, không có quyền tự thay đổi dữ liệu học viên ngoài các API được máy chủ điều phối [TV1; TV3].'),
p('Chu trình chính là: thiết lập mục tiêu → đánh giá đầu vào → nhận kế hoạch → học hoặc luyện tập → nhận phản hồi → cập nhật lịch sử và tiến độ. Ngoài kế hoạch, người học có thể chủ động chọn bài; hoạt động đó được ghi lịch sử nhưng không tự động trở thành nhiệm vụ vốn có trong kế hoạch ngày. Phân biệt này giúp mẫu số hoàn thành kế hoạch giữ ý nghĩa.'),
h('3.2','Yêu cầu chức năng'),
tab('3.1','Nhóm yêu cầu chức năng',['Mã','Chức năng','Kết quả mong đợi'],[
['FR01','Tài khoản và hồ sơ','Đăng ký/đăng nhập, làm mới phiên, đăng xuất, mục tiêu và thời gian học.'],
['FR02','Đánh giá đầu vào','Khởi tạo hoặc tiếp tục phiên, gửi đáp án hợp lệ, xem kết quả; không trả đáp án đúng trước khi được phép.'],
['FR03','Kế hoạch cá nhân','Chọn bài phù hợp mức luyện, lịch sử, ưu tiên kỹ năng và ngân sách thời gian.'],
['FR04','Đọc và Nghe','Chuẩn bị, học, làm câu hỏi, nộp bài, xem giải thích và lịch sử.'],
['FR05','Ngữ pháp','Duyệt chủ đề, xem nội dung và quan hệ tiên quyết; thực hiện bài tập tương ứng.'],
['FR06','Từ vựng và từ điển','Tạo bộ từ, lưu từ, quản lý ảnh, tra cứu, ôn và đồng bộ kết quả.'],
['FR07','Nói và hội thoại AI','Chọn chế độ, ghi âm hoặc kết nối hội thoại, nộp chấm, nhận phản hồi và xem lại.'],
['FR08','Viết và gia sư AI','Chọn đề, soạn bài, nhận đánh giá theo tiêu chí; hỏi đáp trong ngữ cảnh học tập.'],
['FR09','Thăng bậc và tiến độ','Kiểm tra điều kiện, thực hiện các chặng, tổng hợp kết quả; hiển thị lịch sử và thời lượng.'],
['FR10','Quản trị và vận hành','Biên tập học liệu, nhập lô, xem học viên, nhật ký, media và tình trạng dịch vụ.']],[12,28,60]),
p('Mỗi chức năng có điều kiện trước và sau riêng. Một yêu cầu HTTP thành công chưa đủ để kết luận chức năng hoàn tất: trạng thái lưu trong cơ sở dữ liệu, quyền sở hữu, số phiên bản và kết quả trả về phải thống nhất. Khi mất kết nối sau lúc máy chủ đã ghi dữ liệu, thao tác gửi lại cần đọc được kết quả cũ hoặc bị từ chối có giải thích, tránh tạo thêm một lần học.'),
h('3.3','Yêu cầu phi chức năng'),
tab('3.2','Yêu cầu chất lượng và phương pháp đánh giá',['Mã','Yêu cầu','Phương pháp kiểm chứng'],[
['NFR01','Bảo mật và riêng tư','Xác thực, quyền sở hữu từng tài nguyên; kiểm tra khóa dịch vụ không xuất hiện trong phản hồi.'],
['NFR02','Nhất quán dữ liệu','Thử gửi lại cùng lệnh, cập nhật version cũ, nộp đồng thời và rollback lỗi.'],
['NFR03','Khả năng phục hồi','Mất mạng, AI lỗi/quá hạn, media lỗi; tiếp tục hoặc thông báo trạng thái phù hợp.'],
['NFR04','Khả năng sử dụng','Chữ dễ đọc, trạng thái tải/lỗi, điều hướng nhất quán, cho phép xem lại và thao tác tiếp.'],
['NFR05','Hiệu năng','Đo độ trễ theo luồng, bộ nhớ, khởi động; chỉ đặt kết luận định lượng khi có bản ghi đo.'],
['NFR06','Khả năng bảo trì và tái lập','Mô-đun, migration, nội dung có kiểm định; lưu commit, cấu hình và nguồn số liệu.']],[13,31,56]),
p('Các yêu cầu chất lượng ở Bảng 3.2 là tiêu chí cần kiểm chứng, không mặc nhiên là kết quả đã đạt. Đặc biệt, chưa đặt ngưỡng thời gian đáp ứng hoặc số người dùng đồng thời vào phần kết quả khi chưa có phép thử tải với cấu hình máy chủ và phân phối dữ liệu cụ thể.'),
h('3.4','Đặc tả các trường hợp sử dụng chính'),
sub('3.4.1','UC01 - Đánh giá đầu vào thích ứng'),
p('Tác nhân là học viên đã đăng nhập. Điều kiện trước là có ngân hàng câu hỏi hợp lệ và quyền mở phiên. Luồng chính: ứng dụng yêu cầu bắt đầu; máy chủ tạo hoặc trả phiên hiện hữu; bộ chọn lấy câu ứng viên; ứng dụng hiển thị câu; học viên gửi phương án; máy chủ kiểm tra trạng thái, chấm và lưu phản hồi; thuật toán cập nhật ước lượng và chọn câu kế tiếp; khi đủ điều kiện, máy chủ lưu kết quả để ứng dụng hiển thị.'),
p('Luồng thay thế gồm gửi đáp án cho câu không thuộc phiên, gửi version cũ, mất mạng và dịch vụ ML không đáp ứng. Dữ liệu không hợp lệ bị từ chối. CAT có lớp dự phòng nội tiến trình; lựa chọn tuần tự là tầng dự phòng cuối khi cả bước chọn thích ứng phát sinh lỗi. Điều kiện sau là kết quả có thể truy lại, lịch sử trước đó được giữ theo nghiệp vụ, và dữ liệu trả về trước khi làm không chứa correctOption [TV3].'),
sub('3.4.2','UC02 - Học Đọc/Nghe và xem giải thích'),
p('Học viên chọn bài trong kế hoạch hoặc thư viện. Hệ thống lấy nội dung bài học, mở lượt học và cung cấp phần chuẩn bị; với Nghe, tệp âm thanh được phát cùng dữ liệu hỗ trợ của bài. Học viên làm câu hỏi, nộp bài rồi xem điểm, đáp án và giải thích. Máy chủ lưu phiên bản nội dung hoặc ảnh chụp phục vụ đối chiếu, đồng thời ghi nhận việc lộ đáp án để tránh dùng lại một lượt đã biết lời giải như bằng chứng mới.'),
p('Nếu AI giải thích không có kết quả, ứng dụng cần hiển thị phản hồi có căn cứ từ bài học hoặc trạng thái chưa thể giải thích, tùy luồng hiện hành. Không được thay đổi điểm trắc nghiệm đã được máy chủ chấm chỉ vì lời giải AI khác đi. Điều kiện sau là lịch sử lượt học và dữ liệu tiến độ truy được theo học viên, bài và thời điểm.'),
sub('3.4.3','UC03 - Ôn bộ từ và đồng bộ'),
p('Học viên chọn bộ từ và phạm vi ôn. Máy chủ tạo lượt ôn với hàng đợi cố định. Ứng dụng lần lượt hiển thị, cho nhớ lại hoặc lật thẻ và thu đánh giá. Các kết quả được giữ cục bộ rồi gửi theo lô với commandId và expectedVersion. Máy chủ xác minh từng từ thuộc phiên, không bị trùng, chưa hoàn tất trước đó và mức đánh giá phù hợp với kết quả nhớ lại.'),
p('Khi lệnh được gửi lại, hệ thống đối chiếu biên nhận thay vì áp dụng lần hai. Khi phiên đã thay đổi ở nơi khác, máy chủ trả xung đột để ứng dụng tải lại. Điều kiện sau là phiên ôn, trạng thái từ và kết quả phản hồi thống nhất. Bộ từ bị sửa hoặc xóa trong lúc ôn cần được xử lý bằng thông tin phiên bản và quyền sở hữu [TV3].'),
sub('3.4.4','UC04 - Đánh giá thăng bậc CEFR'),
p('Học viên kiểm tra điều kiện và mở phiên thăng bậc. Bốn chặng gồm Đọc, Nghe, Nói và Viết; các điều kiện về thời gian, số lần thực hiện, ngưỡng chặng và điểm tổng được máy chủ áp dụng. Khi đủ kết quả, hệ thống tổng hợp để quyết định trạng thái và cập nhật mốc nếu đạt. Kết quả lỗi kỹ thuật phải được phân biệt với không đạt năng lực.'),
p('Theo level-up.policy.ts, hệ thống có cửa sổ phiên và cooldown 7 ngày, tối đa 2 lượt cho mỗi chặng, thời gian MCQ 600 giây và ngưỡng tổng 70. Đọc/Nghe có điểm sàn 60, Nói/Viết có điểm sàn 55; các ngưỡng đạt chặng còn được xét trong chính sách. Đây là quy tắc nội bộ đang có trong mã, chưa phải ngưỡng đã được hiệu chuẩn độc lập [TV3].'),
h('3.5','Truy vết yêu cầu'),
tab('3.3','Truy vết yêu cầu tới thiết kế và kiểm thử',['Yêu cầu','Mô-đun','Bằng chứng cần đối chiếu'],[
['FR01, NFR01','auth, security; mobile auth','Token, phiên làm mới, guard và kịch bản đăng xuất.'],
['FR02, NFR02','placement, ml','AdaptiveSequencingService, irt.py, InProcessCatFallback.'],
['FR03-FR05, NFR02','learning, planning, grammar','Ảnh chụp nội dung, answer exposure, adaptive-v3, kiểm định DAG.'],
['FR06, NFR02-NFR03','vocabulary, media','Biên nhận commandId; version; ôn theo lô; kiểm thử VocabularyReviewService.'],
['FR07-FR08, NFR03','speaking, assessment, ai-tutor, ML','Trạng thái chấm; đầu vào âm thanh/bài viết; lỗi nhà cung cấp.'],
['FR09, NFR02','level-up, planning','Chính sách thăng bậc; thời lượng hoạt động; kiểm thử LevelUpPolicy.'],
['FR10, NFR01-NFR06','admin, web, CI/CD','Phân quyền, kiểm định nhập, audit và cấu hình triển khai.']],[24,29,47]),
h('3.6','Tổng kết chương'),
p('Các yêu cầu tập trung vào chu trình học, quyền sở hữu và tính nhất quán kết quả. Những trường hợp sử dụng cho thấy thiết kế dữ liệu và trạng thái phiên có vai trò tương đương thuật toán lựa chọn nội dung, làm cơ sở cho kiến trúc ở Chương 4.')],header='Chương 3: Phân tích yêu cầu')

CH4=sec('CHƯƠNG 4: THIẾT KẾ HỆ THỐNG',[
h('4.1','Kiến trúc tổng thể'),
p('LingoRoad được tổ chức thành bốn khối ứng dụng: Flutter cho người học, Next.js cho web, NestJS cho nghiệp vụ và FastAPI cho thuật toán/AI. PostgreSQL lưu dữ liệu nghiệp vụ thông qua Prisma. Máy chủ NestJS giữ trách nhiệm xác thực, quyền sở hữu và ghi dữ liệu; ứng dụng không trực tiếp dùng khóa AI để chấm bài hoặc tự ghi kết quả vào cơ sở dữ liệu [TV3].'),
fig('4.1','fig_4_1_system_architecture.png','Sơ đồ kiến trúc tổng thể đã được xây dựng cho LingoRoad'),
p('Luồng điển hình là: màn hình Flutter → lớp điều phối/repository → API client → controller và guard NestJS → service/use case → Prisma → PostgreSQL → DTO phản hồi → trạng thái hiển thị. Khi cần thuật toán hoặc AI, service gọi MlClientService, dịch vụ này chuyển yêu cầu sang FastAPI rồi nhận kết quả để xử lý nghiệp vụ. Phân chia như vậy cho phép kiểm thử logic và đầu vào/đầu ra từng lớp [TV3; W1; W2].'),
tab('4.1','Phân nhóm 16 thư mục mô-đun backend',['Nhóm','Mô-đun','Trách nhiệm'],[
['Nền tảng','prisma, security, media, ml','Truy cập dữ liệu, bảo mật, phân phối media và cầu nối dịch vụ ML.'],
['Tài khoản','auth, notifications','Danh tính, hồ sơ, mục tiêu và thông báo.'],
['Đánh giá','placement, assessment, level-up','Đầu vào CAT, ngân hàng/ma trận, Viết và đánh giá thăng bậc.'],
['Học tập','learning, planning, grammar, vocabulary','Bài học, lựa chọn kế hoạch, ngữ pháp và bộ từ cá nhân.'],
['Luyện tập và hỗ trợ','speaking, ai-tutor','Ghi âm, hội thoại, phản hồi nói và hỏi đáp học tập.'],
['Quản trị','admin','Quản lý nội dung, học viên, kiểm toán và thao tác vận hành.']],[25,32,43]),
p('Các thư mục mô-đun không đồng nghĩa có 16 dịch vụ mạng độc lập: phần nghiệp vụ NestJS vẫn là một ứng dụng có cấu trúc mô-đun. PlanningModule được dùng trong các mô-đun nghiệp vụ cần điều phối. Ranh giới này giúp trình bày đúng kiến trúc thực tế, tránh gọi mọi mô-đun là một microservice.'),
h('4.2','Thiết kế dữ liệu'),
p('Tệp schema.prisma có 35 khai báo model tại mốc khảo sát. Việc đếm model là kiểm kê cấu trúc mã; muốn khẳng định cơ sở dữ liệu đang chạy có đúng lược đồ đó cần kiểm tra migration và môi trường tương ứng. Báo cáo phân nhóm các thực thể để giải thích quan hệ, không xem số bảng là chỉ số chất lượng kiến trúc [TV3].'),
fig('4.2','fig_4_2_prisma_domains.png','Phân nhóm các thực thể Prisma theo miền nghiệp vụ'),
tab('4.2','Các quan hệ dữ liệu tiêu biểu',['Miền','Thực thể','Quan hệ và mục đích'],[
['Tài khoản','User, UserProfile, RefreshSession','Một người dùng có hồ sơ và nhiều phiên làm mới; phiên được thu hồi theo nghiệp vụ.'],
['Đánh giá đầu vào','PlacementSession, AssessmentItem, AssessmentResponse','Phiên gắn học viên; phản hồi gắn câu hỏi; lưu trạng thái và ước lượng.'],
['Học tập','LearningUnit, LearningLesson, LearningAttempt, LearningAttemptAnswer','Đơn vị chứa bài; một người học có nhiều lượt; câu trả lời thuộc lượt.'],
['Thích ứng và tiến độ','LearningDayPlan, LearningSkillLevel, LearningSkillLevelEvent, LearningAnswerExposure','Lưu kế hoạch, mức luyện, sự kiện đổi mức và việc đã lộ đáp án.'],
['Thời lượng','LearningActivitySession, LearningActivitySegment','Phiên hoạt động chứa các đoạn thời gian được máy chủ tổng hợp.'],
['Ngữ pháp','GrammarTopic, GrammarPrerequisite','Phân cấp danh mục và quan hệ tiên quyết giữa chủ điểm.'],
['Từ vựng','VocabularyDeck, VocabularyWord, VocabularyReviewAttempt, VocabularyReviewItem, VocabularyCommandReceipt','Bộ từ thuộc người học; phiên ôn và biên nhận bảo vệ đồng bộ.'],
['Nói/hội thoại','SpeakingPrompt, SpeakingSubmission, VoiceConversation, VoiceConversationTurn','Lưu đề, bài nộp, phiên hội thoại và từng lượt phát ngôn.'],
['Thăng bậc và vận hành','LevelUpSession, LevelUpStage, AuditLog, UserNotification','Theo dõi các chặng kiểm tra, nhật ký quản trị và thông báo.']],[22,37,41]),
p('Dữ liệu nội dung có thể thay đổi khi quản trị viên biên tập. Vì vậy, kết quả học cần gắn với phiên bản hoặc ảnh chụp nội dung tại thời điểm làm; nếu chỉ đọc lại nội dung hiện tại, điểm và lời giải trong lịch sử có thể không còn tương ứng. LearningAnswerExposure ghi nhận việc tiếp cận đáp án để chính sách mức luyện lựa chọn bằng chứng phù hợp.'),
p('Thiết kế giao dịch phải bao phủ các bản ghi liên quan của cùng thao tác, chẳng hạn kết thúc lượt ôn và cập nhật trạng thái từ. Khóa lạc quan sử dụng version để phát hiện dữ liệu cũ; biên nhận commandId phân biệt việc gửi lại một lệnh với yêu cầu mới. Đây là hai vấn đề khác nhau: version kiểm soát cạnh tranh, còn biên nhận kiểm soát áp dụng lặp [TV3].'),
h('4.3','Thiết kế trạng thái phiên'),
fig('4.3','fig_4_3_session_state_machines.png','Các trạng thái phiên kiểm tra và tác vụ chấm trong tài nguyên thiết kế'),
p('Phiên học hoặc kiểm tra phải có chuyển trạng thái hợp lệ. Ví dụ, một phiên đang tiến hành có thể nhận đáp án; phiên đã hoàn tất không được tiếp tục nhận một lần chấm mới bằng dữ liệu cũ. Với tác vụ AI, trạng thái đang chờ, đang xử lý, thành công và lỗi cần được phân biệt; điểm chỉ có ý nghĩa khi phản hồi chấm thỏa điều kiện lưu.'),
p('Khi ứng dụng bị đóng hoặc kết nối gián đoạn, máy chủ vẫn là nguồn tham chiếu về trạng thái đã ghi. Màn hình cần tải lại phiên hoặc lịch sử để tránh tạo phiên thay thế chỉ do mất bộ nhớ cục bộ. Thông tin phiên bản, khóa sở hữu và tính lũy đẳng của lệnh hỗ trợ quá trình khôi phục này.'),
h('4.4','Xử lý cạnh tranh, thời gian và lỗi'),
fig('4.4','fig_4_4_optimistic_lock_sequence.png','Minh họa kiểm tra phiên bản và phản hồi xung đột'),
p('Trong đồng bộ từ vựng, mỗi lô kết quả mang commandId, expectedVersion và danh sách kết quả. Máy chủ kiểm tra phiên thuộc người dùng, phiên còn hoạt động và phiên bản còn đúng; tiếp theo kiểm tra từng phần tử rồi ghi trong giao dịch. Nếu commandId đã được xử lý, biên nhận cho phép trả kết quả tương ứng mà không tạo thêm lượt đánh giá [TV3].'),
p('Thời gian học không nên tính đơn giản bằng thời điểm đóng trừ thời điểm mở bài: người học có thể rời ứng dụng, khóa máy hoặc mở hai thiết bị. Thiết kế hiện tại có phiên và đoạn hoạt động, kết hợp đồng hồ đơn điệu ở phía thiết bị và phép hợp khoảng ở phía máy chủ. Kiểu khoảng thời gian PostgreSQL hỗ trợ biểu diễn các đoạn và kiểm tra giao nhau [TV3; W3].'),
eq('4.1','T_hoạt_động = độ_dài( ⋃_j [s_j, e_j) )'),
p('Công thức (4.1) biểu diễn nguyên tắc không cộng hai lần phần giao nhau của các đoạn. Việc áp dụng còn phải cắt theo ngày và múi giờ, loại đoạn không hợp lệ, và thống nhất nguồn số liệu giữa Trang chủ và Tiến độ. Tính đúng cần được xác nhận bằng kiểm thử dữ liệu biên và cơ sở dữ liệu thật, không chỉ bằng ảnh biểu đồ.'),
tab('4.3','Các tình huống lỗi và nguyên tắc phản hồi',['Tình huống','Thiết kế xử lý','Giới hạn cần kiểm chứng'],[
['ML CAT quá hạn','Thử lớp CAT dự phòng nội tiến trình; tầng chọn tuần tự là dự phòng cuối.','Đối chiếu kết quả Python/TypeScript và cấu hình ngân hàng.'],
['Lỗi dịch vụ chấm AI','Giữ trạng thái lỗi, cho tải lại hoặc thử theo luồng; không ghi điểm 0 vì lỗi mạng.','Cần thử lỗi nhà cung cấp và quá hạn ở môi trường thật.'],
['Gửi lặp hoặc version cũ','Dùng biên nhận hoặc phản hồi xung đột; ứng dụng tải lại trạng thái.','Cần kiểm thử cạnh tranh trên PostgreSQL.'],
['Media không tải được','Hiển thị lỗi có hướng xử lý; không làm mất lịch sử hoặc nội dung khác.','Kiểm tra mạng chậm, URL sai và quyền truy cập.'],
['Tra cứu ngoài không sẵn sàng','Sử dụng các lớp từ điển/dữ liệu cục bộ theo cấu hình.','Phải phân biệt dữ liệu nằm trên thiết bị với dữ liệu cục bộ máy chủ.']],[26,40,34]),
h('4.5','Thiết kế thích ứng và tích hợp KT'),
p('Chính sách kế hoạch ngày có hằng CURRENT_PLAN_POLICY_VERSION bằng adaptive-v3. Đầu vào gồm bài học được xuất bản, kết quả trước đó, ngày, số phút mục tiêu, kỹ năng ưu tiên và dữ liệu mức luyện. Hàm xây kế hoạch lọc bài đủ điều kiện, ưu tiên bài mới phù hợp hoặc bài cần ôn, đồng thời giữ tính ổn định của các nhiệm vụ đã có [TV3].'),
p('Mức luyện Đọc có điều kiện hai bài khác nhau, đúng mức hiện tại, có kết quả hoàn tất và hợp lệ theo kiểm soát lộ đáp án. Hai bài đều đạt tỷ lệ ít nhất 0,8 có thể dẫn đến tăng một bậc nếu có học liệu đích; hai bài đều dưới 0,5 có thể dẫn đến giảm một bậc khi có đủ bài chưa lộ đáp án ở mức thấp hơn. Điều kiện này nhằm tránh tăng/giảm từ một lượt làm lại hoặc tạo ngõ cụt học liệu [TV3].'),
p('Mức luyện thích ứng và mốc CEFR được xác nhận cần được hiển thị bằng ngôn ngữ khác nhau. Hoàn thành nhiều bài có thể mở điều kiện thử thăng bậc, nhưng không trực tiếp chứng minh đã đạt tất cả kỹ năng của bậc tiếp theo. Thiết kế Level-Up bổ sung các chặng Đọc, Nghe, Nói và Viết để tạo kết quả tổng hợp riêng.'),
p('Đối với KT, máy chủ có phương thức predictKt và FastAPI có tuyến /kt/predict. Tuyến trả lỗi 503 nếu checkpoint không tồn tại; việc có endpoint không đủ chứng minh lộ trình đang sử dụng nó. Tệp manifest ghi saint-plus-ednet là shadow-blocked. Trước tích hợp, cần ánh xạ học liệu, dữ liệu chuỗi nội bộ, thẩm định độc lập và cơ chế chạy đối chiếu không chi phối người học [TV3].'),
h('4.6','Giao diện và trải nghiệm người học'),
p('Điều hướng chính có năm thẻ: Trang chủ, Học, Từ của tôi, Luyện tập và Tiến độ. Vai trò thiết kế Figma LingoRoad2 được ghi nhận theo tài liệu nhóm [TV1]. Các ảnh sau được lấy từ tài nguyên đã có trong kho, dùng minh họa luồng; chúng không xác nhận giao diện của mọi thay đổi cục bộ mới nhất.'),
fig('4.5','screen_4_5_home_progress.png','Minh họa Trang chủ và lộ trình tiến độ',14),
p('Trang chủ tập trung vào hoạt động hôm nay, nhiệm vụ và mục tiêu thời gian. Tiến độ trình bày lịch sử, mức luyện hoặc mốc năng lực theo dữ liệu được máy chủ cung cấp. Các nhãn cần cho người học hiểu số đang xem là số bài hoàn tất, thời gian hoạt động hay kết quả đánh giá; tránh dùng một tỷ lệ cho nhiều khái niệm.'),
fig('4.6','screen_4_6_learn_reading.png','Minh họa thư viện học và luyện Đọc',14),
p('Luồng Đọc chia rõ nội dung, câu hỏi và kết quả. Tương tác tra từ hoặc hỏi AI cần cho phép quay lại câu đang làm mà không mất lựa chọn. Bài Nghe còn cần trạng thái tải âm thanh, phát/tạm dừng và chuẩn bị trước khi vào phần kiểm tra.'),
fig('4.7','screen_4_7_listening.png','Minh họa danh sách và phần chuẩn bị bài Nghe',14),
fig('4.8','screen_4_8_voice_writing.png','Minh họa phản hồi hội thoại và thư viện đề Viết',14),
p('Với Nói và Viết, màn hình kết quả cần tách phản hồi theo tiêu chí, phần cần sửa và hành động luyện tiếp. Điểm hiển thị trong ảnh là ví dụ của phiên đã chụp, không phải số đo tổng hợp về độ chính xác mô hình hoặc hiệu quả học tập.'),
fig('4.9','screen_4_9_vocabulary.png','Minh họa bộ từ cá nhân và chi tiết từ',14),
fig('4.10','screen_4_10_placement_adaptive.png','Minh họa kết quả đầu vào và mức luyện được đề xuất',14),
p('Trạng thái tải, lỗi, chưa có dữ liệu và khách xem thử cần khác biệt với dữ liệu thật. Bộ mô phỏng web giải thích thuật toán cho người xem; cổng quản trị có phân quyền và thao tác biên tập. Không lấy kết quả simulator làm kết quả đánh giá học viên.'),
h('4.7','Tổng kết chương'),
p('Kiến trúc tách giao diện, nghiệp vụ, dữ liệu và dịch vụ AI. Ba cơ chế xuyên suốt là lưu trạng thái/phiên bản, kiểm soát quyền sở hữu và phân biệt kết quả có bằng chứng với thông tin minh họa. Những quyết định này được cụ thể hóa ở các mô-đun triển khai trong Chương 5.')],header='Chương 4: Thiết kế hệ thống')

CH5=sec('CHƯƠNG 5: TRIỂN KHAI HỆ THỐNG',[
h('5.1','Tổ chức mã nguồn và môi trường'),
p('Kho mã được chia thành apps/mobile, apps/backend, apps/ml và apps/web-frontend. Mobile sử dụng Dart/Flutter; backend dùng TypeScript/NestJS và Prisma; ML dùng Python/FastAPI cùng các thành phần mô hình; web dùng Next.js. Tại mốc khảo sát, pubspec.yaml khai báo 1.0.8+4012. Phiên bản khai báo trong mã không thay thế thông tin bản APK đã cài hay trạng thái triển khai Azure.'),
tab('5.1','Vị trí các thành phần triển khai',['Thành phần','Đường dẫn','Nội dung'],[
['Ứng dụng di động','apps/mobile/lib','Màn hình học, luyện tập, từ vựng, hồ sơ, tiến độ; trạng thái và kết nối API.'],
['Máy chủ','apps/backend/src/modules','Controller, dịch vụ nghiệp vụ, quyền truy cập, dữ liệu và cầu nối ML.'],
['Lược đồ và học liệu','apps/backend/prisma','Schema, migration, bộ nạp và kiểm định nội dung.'],
['Thuật toán/AI','apps/ml/lingoroad_ml','IRT/CAT, mô hình KT, API chấm và hỗ trợ học tập.'],
['Web','apps/web-frontend/src','Trang công khai, simulator và cổng quản trị.'],
['Triển khai/kiểm thử','Docker, infra, .github/workflows','Đóng gói, khai báo hạ tầng và các bước CI/CD.']],[24,35,41]),
p('Cấu hình CI có bước cài phụ thuộc, sinh Prisma Client, build, kiểm tra lược đồ và chạy kiểm thử; PostgreSQL và Firebase Emulator được cấu hình cho các nhóm kiểm thử cần dịch vụ tương ứng. Đây là bằng chứng về quy trình đã khai báo. Kết luận một lần triển khai thành công cần thêm kết quả chạy pipeline của đúng commit và kiểm tra dịch vụ sau triển khai [TV3].'),
h('5.2','Xác thực, hồ sơ và thông báo'),
p('Luồng xác thực kết hợp Firebase với phiên truy cập ứng dụng ở backend. Khi nhận yêu cầu được bảo vệ, máy chủ xác định người dùng trước khi truy cập hồ sơ hoặc tài nguyên học tập. Mục tiêu, kỹ năng ưu tiên và thời gian học được lưu để phục vụ lập kế hoạch. Khóa dịch vụ và thông tin máy chủ được quản lý ở lớp cấu hình, không đưa vào nội dung báo cáo hoặc ảnh chụp.'),
p('Khi đăng xuất hoặc đổi tài khoản, dữ liệu đệm và trạng thái màn hình phải được xử lý theo danh tính mới. Chế độ xem thử cần có nguồn dữ liệu tách biệt để người dùng không nhầm tiến độ mẫu với kết quả đã lưu. Hệ thống thông báo kết hợp dữ liệu nghiệp vụ trên máy chủ và phần nhắc học trên ứng dụng; thông báo trùng cần được kiểm soát bằng khóa hoặc dấu vết sự kiện.'),
h('5.3','Kho học liệu và kiểm định'),
p('Các bộ nạp học liệu tổ chức câu hỏi đầu vào, bài học, ngữ pháp, từ vựng và đề luyện tập. Chạy bộ nạp không phải cùng việc với kiểm định: chế độ --validate kiểm tra payload trước khi ghi cơ sở dữ liệu. Lệnh npm run seed:all:validate --workspace apps/backend đã hoàn tất với mã thoát 0 trong lượt nghiên cứu này, thông báo các payload Placement, Grammar và Learning hợp lệ.'),
p('Kiểm định hình dạng dữ liệu, định danh và quan hệ tiên quyết giúp giảm lỗi nhập nội dung. Tuy vậy, kiểm định tự động không xác nhận văn phong tự nhiên, đáp án không mơ hồ, độ khó thực hoặc tính đúng sư phạm. Nhóm cần rà soát học liệu theo người biên soạn và phiên bản; các ảnh hoặc âm thanh từ nguồn khác cần giữ thông tin tác giả và điều kiện sử dụng.'),
h('5.4','Placement và các chặng thăng bậc'),
p('AdaptiveSequencingService nhận phản hồi đã có và tập câu ứng viên, lọc câu đã trả lời, ánh xạ tham số IRT rồi gọi MlClientService.selectNextCatItem. Phía FastAPI, /cat/select ước lượng theta, SE và chọn next_item_id. Lớp toPublic loại correctOption khỏi dữ liệu câu hỏi trả cho ứng dụng [TV3].'),
p('MlClientService đặt thời hạn 3 giây cho lời gọi CAT và chuyển sang InProcessCatFallback khi thất bại. Lớp dự phòng có cùng dạng hàm xác suất, thông tin và lưới 161 điểm; nếu bước chọn ở tầng điều phối vẫn lỗi, dịch vụ chọn câu còn lại theo thứ tự. Mô tả hai tầng này tránh gọi mọi chế độ dự phòng là chọn ngẫu nhiên hoặc tuần tự.'),
tab('5.2','Thông số Level-Up đang có trong chính sách',['Tham số','Giá trị','Ý nghĩa'],[
['Kỹ năng','Đọc, Nghe, Nói, Viết','Bốn chặng được tổng hợp trong một phiên.'],
['Mốc sẵn sàng','0,8','Một điều kiện mở kiểm tra; còn các lý do đủ điều kiện khác.'],
['Cửa sổ phiên/cooldown','7 ngày / 7 ngày','Thời hạn và điều kiện chờ được áp theo trạng thái.'],
['MCQ','10 câu; 600 giây','Áp dụng cho chặng trắc nghiệm; có khoảng dung sai trong mã.'],
['Số lượt chặng','Tối đa 2','Không đồng nhất số lần mở màn hình với lượt được ghi.'],
['Điểm tổng','Ngưỡng 70','Còn yêu cầu hoàn tất chặng và điểm sàn.'],
['Điểm sàn','Đọc/Nghe: 60; Nói/Viết: 55','Ngăn điểm mạnh một kỹ năng bù hoàn toàn kỹ năng quá thấp.']],[27,28,45],source='Nguồn: apps/backend/src/modules/level-up/level-up.policy.ts [TV3].'),
p('Các tham số trên là chính sách sản phẩm tại mốc khảo sát. Báo cáo cần tách chúng khỏi tham số mô phỏng CAT và ngưỡng được dùng trong bài báo gốc. Thay đổi ngưỡng đòi hỏi cập nhật đặc tả, kiểm thử và giải thích hiển thị cho người học.'),
h('5.5','Đọc/Nghe, kế hoạch và tiến độ'),
p('Luồng học tạo lượt gắn với bài và nội dung cần đối chiếu, nhận câu trả lời rồi chấm theo đáp án máy chủ. Giải thích AI được thực hiện như một lớp hỗ trợ sau khi kiểm tra điều kiện xem lời giải. Tra từ theo ngữ cảnh có thể hỗ trợ đọc hiểu; việc lưu từ nên có trạng thái xác nhận để học viên biết dữ liệu đã được đưa vào bộ từ.'),
p('Bộ xây kế hoạch đọc mục tiêu và lịch sử, lọc nội dung đủ điều kiện và tạo danh sách trong ngân sách thời gian. Khi bài được hoàn tất, lịch sử là đầu vào cho lần tổng hợp tiếp theo. Các lượt học ngoài kế hoạch vẫn có thể đóng góp vào lịch sử hoặc dữ liệu hoạt động, nhưng không được làm sai ý nghĩa các nhiệm vụ ban đầu trong ngày.'),
p('Tiến độ lấy dữ liệu tổng hợp từ bài làm, mức kỹ năng và các đoạn hoạt động. Số phút dự kiến của kế hoạch và số phút hoạt động đã ghi là hai trường khác nhau; một bài được gán 10 phút không có nghĩa người học thực sự học 10 phút. Các biểu đồ và mốc cần sử dụng cùng quy tắc tổng hợp để tránh mâu thuẫn giữa màn hình.'),
h('5.6','Từ vựng, media và tra cứu'),
p('VocabularyReviewService tạo lượt ôn theo bộ từ thuộc người học. Thứ tự chọn ưu tiên lastPresentedAt rồi lastReviewedAt, với các giá trị chưa có được đặt trước. Khi đánh giá, EASY chuyển từ sang REMEMBERED; các mức còn lại giữ NEEDS_REVIEW. BatchSubmit kiểm tra phiên bản, trạng thái, từ trùng và các kết quả chưa hợp lệ trước khi cập nhật [TV3].'),
p('Cơ chế biên nhận do VocabularyCommandService điều phối giúp một lệnh gửi lại không được áp dụng lần hai. Luồng nhập lại từ còn kiểm tra kết quả nhớ lại; kết quả sai không được gán mức đánh giá phản ánh đã nhớ. Đồng bộ theo lô giảm số lần chờ mạng của từng thẻ nhưng cần lưu dấu các kết quả chưa gửi và phục hồi sau lỗi.'),
p('Ảnh bìa bộ từ, ảnh từ và âm thanh cần đi qua tầng lưu trữ/phân phối của ứng dụng. Kiểm tra loại tệp, kích thước và quyền truy cập là yêu cầu máy chủ; tên tệp do khách cung cấp không đủ xác nhận định dạng. Tra cứu dùng các lớp dữ liệu theo cấu hình, trong đó có thành phần SQLite. Cần phân biệt truy vấn dữ liệu cục bộ của máy chủ với tình huống thiết bị hoàn toàn không có mạng khi mô tả khả năng ngoại tuyến.'),
h('5.7','Nói, hội thoại, Viết và gia sư AI'),
p('Phân hệ Nói tổ chức các chế độ đọc thành tiếng, nói theo chủ đề, thử thách phát âm và mô tả tranh theo học liệu. Ứng dụng ghi âm, cho nghe lại và nộp bài; máy chủ điều phối chấm phát âm hoặc nội dung qua dịch vụ tương ứng. Đề mô tả tranh cần có ngữ cảnh cho bộ chấm mà không để lộ nội dung đáp án như dữ liệu gợi ý ngoài thiết kế.'),
p('Hội thoại AI cần điều phối phiên và từng lượt trao đổi. Luồng kết nối thời gian thực có yêu cầu riêng về vé kết nối, micro, quyền hệ điều hành, mạng và vòng đời ứng dụng. Một kiểm thử mô phỏng phản hồi WebRTC không đủ xác nhận âm thanh hai chiều trên Android; bằng chứng thực phải có thiết bị, cấu hình và dấu vết phiên.'),
p('Luồng Viết lấy đề và tiêu chí từ hệ thống, nhận bài soạn rồi gọi dịch vụ đánh giá theo CEFR. Phản hồi cần phân biệt nhận xét từng tiêu chí với điểm hoặc trạng thái tổng. Chấm bởi LLM có khả năng thay đổi theo cấu hình, prompt và nhà cung cấp; vì vậy cần lưu ngữ cảnh để truy lại, kiểm thử đầu vào rỗng/quá dài và phòng trường hợp nội dung bài viết chứa chỉ dẫn nhằm thay đổi tiêu chí chấm.'),
p('Gia sư AI bổ sung hỏi đáp và giải thích trong quá trình học. Máy chủ có thể tổng hợp ngữ cảnh phù hợp như mức luyện, bài đang học và từ đã lưu. Việc cung cấp ngữ cảnh nên giới hạn theo mục đích, tránh gửi dữ liệu tài khoản không cần thiết. Khi dịch vụ không sẵn sàng, ứng dụng phải báo lỗi có thể phục hồi và giữ nội dung người học đang làm.'),
h('5.8','Web quản trị và quản trị mô hình'),
p('Web công khai có nội dung giới thiệu và simulator, còn khu quản trị cung cấp công cụ học liệu, ngân hàng câu hỏi, học viên, nhập dữ liệu và nhật ký. Quyền quản trị được kiểm tra tại backend; ẩn nút trên giao diện không thay thế phân quyền. Nhập dữ liệu hàng loạt cần tách bước kiểm định và áp dụng để người biên tập xem lỗi trước khi ghi.'),
p('Manifest mô hình ghi cat-eap-3pl là production-baseline, saint-plus-ednet là shadow-blocked và faster-whisper-small là evaluation-only. Đây là thông tin quản trị trong mã, cần được đối chiếu cùng cấu hình runtime nếu muốn kết luận dịch vụ thực đang dùng mô hình nào. Tuyến /kt/predict trả 503 khi không có checkpoint; bài kiểm thử dùng checkpoint khởi tạo chỉ chứng minh hợp đồng API, không chứng minh AUC thực nghiệm [TV3].'),
h('5.9','Tổng kết chương'),
p('Các phân hệ đã có cấu trúc triển khai để phục vụ chu trình từ đánh giá đến học và phản hồi. Bằng chứng mã nguồn cho phép mô tả cơ chế; kết quả vận hành và hiệu quả sư phạm cần được đánh giá bằng phương pháp, môi trường và dữ liệu riêng ở chương tiếp theo.')],header='Chương 5: Triển khai hệ thống')

CH6=sec('CHƯƠNG 6: KIỂM THỬ VÀ ĐÁNH GIÁ',[
h('6.1','Phạm vi và phân loại bằng chứng'),
p('Báo cáo dùng bốn loại bằng chứng: cấu trúc mã nguồn và cấu hình; kiểm thử chạy trực tiếp trong lượt khảo sát; số liệu thực nghiệm đã lưu trong kho; tài liệu hoặc ảnh minh họa trước đó. Mỗi loại hỗ trợ một kết luận khác nhau. Việc có tệp test không đồng nghĩa test đã chạy đạt; có cấu hình triển khai không đồng nghĩa máy chủ hiện khỏe; có số AUC không đồng nghĩa mô hình đã được dùng để chọn bài.'),
p('Mốc kiểm tra là ngày 05/12/2026. Mã HEAD đọc được là eec1ea6; phiên bản khai báo mobile là 1.0.8+4012. Vì có thay đổi cục bộ chưa commit, kết quả chọn lọc dưới đây gắn với thư mục làm việc khảo sát. Không dùng mốc này để khẳng định toàn bộ bộ kiểm thử, pipeline Azure hoặc thiết bị thật đã được nghiệm thu lại.'),
h('6.2','Kết quả kiểm tra trực tiếp'),
tab('6.1','Các kiểm tra đã thực hiện trong lượt khảo sát',['Hạng mục','Cách thực hiện','Kết quả và phạm vi'],[
['Chính sách Level-Up','Jest, level-up.policy.spec.ts','Đạt trong lượt chạy chung 2 suite; kiểm chứng logic chính sách, không gọi AI thật.'],
['Ôn từ vựng','Jest, vocabulary-review.service.spec.ts','Đạt trong lượt chạy chung 2 suite; không thay thế thử đồng bộ hai thiết bị với PostgreSQL thật.'],
['Tổng Jest chọn lọc','--runInBand --runTestsByPath cho hai tệp trên','2/2 suite; 32/32 test; 14,518 giây theo đầu ra công cụ.'],
['Học liệu','npm run seed:all:validate --workspace apps/backend','Mã thoát 0; payload Placement, Grammar và Learning hợp lệ.'],
['Kiểm kê cấu trúc','Đọc app.module.ts, thư mục modules và schema.prisma','16 thư mục mô-đun backend; 35 khai báo model; đây là số đo cấu trúc mã.']],[26,35,39],source='Nguồn: Đầu ra lệnh được ghi nhận trong lượt khảo sát 05/12/2026; xem Phụ lục B.'),
p('Hai suite được chọn vì kiểm tra các quy tắc ảnh hưởng trực tiếp tới phần mô tả thăng bậc và ôn từ. Kết quả 32/32 xác nhận các trường hợp trong hai suite tại môi trường hiện tại. Nó không phải tỷ lệ bao phủ mã, tỷ lệ đạt của toàn kho hay bằng chứng về chất lượng nhận xét AI. Các phần cần môi trường ngoài được liệt kê thành công việc đánh giá tiếp theo.'),
h('6.3','Kế hoạch kiểm thử theo luồng'),
tab('6.2','Các nhóm kịch bản cần nghiệm thu đầy đủ',['Luồng','Kịch bản chính','Bằng chứng nên lưu'],[
['Tài khoản','Đăng nhập, token hết hạn, đăng xuất mọi thiết bị; không xem dữ liệu người khác.','Log đã che bí mật, mã test, môi trường xác thực.'],
['Placement','Gửi đúng/sai, gửi lặp, version cũ, mất mạng, ML lỗi; câu nghe có media.','Trace phiên, bản ghi DB, phản hồi API không lộ đáp án.'],
['Đọc/Nghe','Học, nộp, giải thích, làm lại; không tái dùng bằng chứng đã lộ đáp án.','Ảnh hoặc video, snapshot nội dung, truy vấn kết quả.'],
['Tiến độ','Hoạt động vắt ngày, ứng dụng nền, hai thiết bị trùng giờ.','Dữ liệu đoạn thời gian và tổng hợp PostgreSQL.'],
['Từ vựng','Lô bị gửi lại, xung đột, thay nội dung từ khi đang ôn, mất kết nối.','Biên nhận commandId, version, trạng thái từ trước/sau.'],
['Nói/Viết','Âm thanh/bài viết hợp lệ, đầu vào lỗi, AI quá hạn, không ghi điểm do lỗi kỹ thuật.','Tệp đồng ý sử dụng, cấu hình nhà cung cấp, trạng thái và phản hồi.'],
['Web/CMS','Quyền admin, import lỗi, rollback, audit và media.','Kịch bản trình duyệt, log, dữ liệu trước/sau.'],
['Tải và độ ổn định','Nhiều phiên, mạng chậm, AI hạn mức, thời gian dài.','Cấu hình máy, tải, phân vị độ trễ, tài nguyên và tỷ lệ lỗi.']],[22,43,35]),
p('Trong nghiệm thu cuối, nên có tài khoản và bộ dữ liệu thử riêng, ghi commit, phiên bản ứng dụng, thiết bị, cấu hình dịch vụ và thời điểm chạy. Với kiểm thử AI, cần phân biệt mock, âm thanh tổng hợp và giọng người thực. Không dùng điểm từ câu tổng hợp để khẳng định chất lượng đánh giá mọi giọng nói của người học.'),
h('6.4','Kết quả mô phỏng CAT đã lưu'),
p('Tệp apps/ml/reports/cat_simulation.md ghi kết quả mô phỏng với N = 1.000 và ngân hàng 312 câu. Bảng 6.3 chép lại các số đo trong tệp này, không trình bày chúng là kết quả tái chạy ngày 05/12/2026. Một checklist cũ trong EVIDENCE.md chứa cấu hình và số khác; báo cáo ưu tiên tệp kết quả cụ thể, đồng thời giữ sự khác biệt như một hạn chế về truy vết [TV3].'),
tab('6.3','Số liệu CAT trong báo cáo nội bộ',['Chỉ số','CAT','Fixed-30'],[
['Xếp đúng bậc CEFR','0,671','0,618'],
['Sai lệch không quá một bậc','0,997','Không ghi'],
['RMSE của theta','0,431','Không ghi'],
['Số câu trung bình','30,0','30'],
['Số câu trung vị','30','30']],[56,22,22],source='Nguồn: apps/ml/reports/cat_simulation.md [TV3]; số liệu lưu sẵn, chưa tái lập trong lượt này.'),
p('Trong thiết lập được báo cáo, tỷ lệ xếp đúng bậc của CAT cao hơn 5,3 điểm phần trăm. Số câu trung bình bằng nhau nên bảng này không chứng minh CAT rút ngắn bài kiểm tra. Tỷ lệ 0,997 vẫn có ngoại lệ, do đó không được diễn đạt rằng người học luôn được xếp sai tối đa một bậc. Quan trọng hơn, đây là người học mô phỏng theo giả định IRT, chưa phải nghiên cứu trên người dùng thật.'),
p('Mã mô phỏng hiện có ngưỡng SE và số câu tối đa; script có thể dùng ngân hàng tổng hợp khi thiếu tệp đầu vào. Để tái lập, cần lưu ngân hàng đúng 312 câu, mã băm dữ liệu, seed, cấu hình dừng và log chạy. Tham số câu hỏi seed theo quy tắc chưa được hiệu chuẩn trên đáp án thật, còn ánh xạ theta sang CEFR là quy tắc ứng dụng. Vì vậy, kết quả không xác nhận độ giá trị đo lường chuẩn CEFR ngoài môi trường mô phỏng [TV3].'),
h('6.5','Kết quả KT trên EdNet đã lưu'),
p('Tệp kt_results.md mô tả tập con 60.000 người học, 7.504.848 tương tác; chia theo người học 80/10/10; seq_len 100; d = 128; batch 128; Adam với learning rate 10^-3; 5 epoch mỗi mô hình, chọn checkpoint theo tập validation; AMP trên RTX 4060. Đây là cấu hình được ghi trong báo cáo nội bộ, chưa được kiểm chứng lại bằng log và dữ liệu gốc trong lượt khảo sát [TV3].'),
tab('6.4','Các dòng kết quả nguyên trạng trong kt_results.md',['Mô hình / dòng báo cáo','Val AUC','Test AUC'],[
['dkt','0,7593','0,7565'],['dkvmn','0,7588','0,7558'],['saint_plus - dòng 1','0,7619','0,7586'],['saint_plus - dòng 2','0,7475','0,7516']],[56,22,22],source='Nguồn: apps/ml/reports/kt_results.md [TV3]. Tệp không ghi đủ run ID/seed để giải thích hai dòng SAINT+.'),
p('Giá trị Test AUC cao nhất trong bảng là 0,7586, chênh 0,0021 so với DKT. Không có độ lệch chuẩn, nhiều seed hoặc kiểm định thống kê nên chưa kết luận ưu thế có ý nghĩa thống kê. Dòng SAINT+ thứ hai phải được giữ như một kết quả chưa rõ cấu hình, không tự gán là thí nghiệm thay siêu tham số khi tệp nguồn không nói như vậy.'),
p('AUC đánh giá khả năng xếp hạng dự đoán đúng/sai trên tập kiểm thử, không phải tỷ lệ xếp đúng CEFR và không đo trực tiếp mức tăng năng lực sau học. EdNet cũng không tự cung cấp ánh xạ cho mọi câu hỏi nội bộ LingoRoad. Manifest hiện ghi saint-plus-ednet là shadow-blocked; kết quả nghiên cứu này không được diễn đạt thành DKT đang điều khiển lộ trình của mọi học viên [TV3].'),
h('6.6','Đánh giá mức độ đạt mục tiêu'),
tab('6.5','Đánh giá theo bằng chứng có thể truy vết',['Mục tiêu','Kết quả đối chiếu','Giới hạn'],[
['MT01','Có các mô-đun tài khoản, bảo mật và hồ sơ.','Cần nghiệm thu đầy đủ các trường hợp xác thực và sở hữu dữ liệu.'],
['MT02','Có CAT Python, dự phòng TypeScript và số liệu mô phỏng.','Chưa tái lập mô phỏng; cần hiệu chuẩn ngân hàng và đối chiếu người dùng thật.'],
['MT03','Có mô hình KT, API và bảng AUC.','Chưa tái huấn luyện; thiếu run ID cho hai dòng SAINT+; còn shadow-blocked.'],
['MT04','Có adaptive-v3, dữ liệu lượt học và tiến độ.','Cần đo nhất quán đa thiết bị và đánh giá dài hạn.'],
['MT05','Có các luồng Nói, Viết, AI và trạng thái chấm.','Chưa đo độ đồng thuận với người chấm trong lượt này.'],
['MT06','Có CMS, cấu hình triển khai, kiểm định seed; 32 test chọn lọc đạt.','Chưa chạy toàn bộ E2E, thử tải hay xác nhận dịch vụ Azure hiện tại.']],[18,42,40]),
h('6.7','Hạn chế và thiết kế đánh giá tiếp theo'),
p('Hạn chế về độ giá trị nội tại gồm kiểm thử chọn lọc và thiếu môi trường dịch vụ thật trong lượt khảo sát. Hạn chế về tái lập gồm ngân hàng mô phỏng chưa được đóng gói cùng bản kết quả, log huấn luyện chưa được đối chiếu và cấu hình SAINT+ thứ hai chưa rõ. Hạn chế về độ giá trị bên ngoài gồm chưa có mẫu người học đa dạng, chưa có nghiên cứu học tập dài hạn và chưa đánh giá đầy đủ nhiều giọng nói.'),
p('Một thiết kế đánh giá tiếp theo nên tách ba câu hỏi. Thứ nhất, phần mềm có giữ đúng trạng thái và dữ liệu khi chạy đầy đủ trên thiết bị hay không. Thứ hai, dự đoán và điểm AI có tương quan hoặc đồng thuận với đánh giá độc lập hay không. Thứ ba, lộ trình cá nhân hóa có giúp người học tiến bộ hơn một lộ trình đối chứng hay không. Mỗi câu hỏi cần dữ liệu và phép đo riêng; không dùng tỷ lệ test đạt để thay thế cả ba.'),
p('Trước khi nộp quyển, nhóm cần đóng băng commit và bộ học liệu, lưu kết quả toàn bộ kiểm thử phù hợp, tái lập mô phỏng bằng đầu vào có mã băm, bổ sung log KT và rà soát lời giải với giảng viên. Việc chuyển mô hình nghiên cứu sang phục vụ phải có dữ liệu nội bộ và tiêu chí chấp nhận được thống nhất trước, thay vì quyết định chỉ từ AUC cao nhất trong bảng.'),
h('6.8','Tổng kết chương'),
p('Kiểm tra trực tiếp xác nhận 32 ca trong hai suite và kiểm định payload học liệu đạt tại thư mục khảo sát. Số liệu lưu cho thấy hướng tiếp cận CAT và KT có cơ sở thực nghiệm trong phạm vi được báo cáo, đồng thời còn những hạn chế tái lập và đánh giá ngoài mẫu. Các giới hạn này xác định rõ phần đóng góp hiện tại và công việc tiếp theo.')],header='Chương 6: Kiểm thử và đánh giá')

CONCLUSION=sec('KẾT LUẬN, KIẾN NGHỊ',[
h('1','Kết quả đạt được'),
p('Đồ án xây dựng được một hệ thống phần mềm có cấu trúc phục vụ chu trình học tiếng Anh trên di động: tài khoản và mục tiêu, đánh giá đầu vào, lựa chọn kế hoạch, bài học và luyện tập, phản hồi AI, lịch sử và tiến độ. Các khối Flutter, NestJS, PostgreSQL, FastAPI và Next.js có ranh giới trách nhiệm cho giao diện, nghiệp vụ, dữ liệu và suy luận.'),
p('Về thuật toán, CAT 3PL/EAP có cài đặt và lớp dự phòng; kết quả mô phỏng đã lưu được phân tích với phạm vi và giả định rõ ràng. DKT, DKVMN và SAINT+ có mã nghiên cứu cùng bảng kết quả đối chiếu trên EdNet; trạng thái shadow-blocked được giữ riêng với chính sách adaptive-v3 đang có trong sản phẩm. Đóng góp của đồ án là kết nối hướng nghiên cứu này với kiến trúc thu thập tương tác và quy trình học có thể truy vết.'),
p('Về chất lượng dữ liệu, thiết kế sử dụng phiên bản, ảnh chụp nội dung, dấu lộ đáp án, biên nhận lệnh và đoạn hoạt động để giải quyết các sai lệch thường gặp khi học trực tuyến. Lượt khảo sát đã chạy hai suite liên quan thăng bậc và ôn từ vựng với 32 ca đạt, cùng kiểm định payload seed thành công. Phạm vi đó được trình bày độc lập với kết quả thực nghiệm và tài liệu nghiệm thu lịch sử.'),
h('2','Hạn chế'),
p('Báo cáo chưa xác lập hiệu quả học tập thực tế bằng nghiên cứu đối chứng, chưa tái lập huấn luyện KT hoặc mô phỏng CAT trong lượt này, và chưa kiểm tra toàn bộ môi trường Azure/thiết bị. Tham số IRT và ngưỡng CEFR nội bộ cần hiệu chuẩn; phản hồi Nói/Viết cần so sánh với người chấm; thư mục làm việc cần đóng băng thành phiên bản nghiệm thu.'),
h('3','Hướng phát triển và kiến nghị'),
p('Ưu tiên tiếp theo là hoàn thiện bằng chứng tái lập: ngân hàng có mã băm, log kiểm thử, cấu hình chạy và dữ liệu đã ẩn danh. Sau đó, thu thập chuỗi tương tác nội bộ với sự đồng ý phù hợp, thiết kế đánh giá độc lập, thẩm định ánh xạ học liệu và chạy KT ở chế độ đối chiếu trước khi cho chi phối lộ trình. Các cải tiến UI và phản hồi AI cần được đánh giá bằng nhiệm vụ cụ thể của người học.'),
p('Nhóm kiến nghị giảng viên hướng dẫn rà soát tên đề tài, phạm vi chấp nhận của phần nghiên cứu DKT và bộ tiêu chí nghiệm thu. Quyển nộp chính thức cần có phiếu giao nhiệm vụ được phê duyệt, xác nhận phân công, chữ ký thật và bản hiệu chỉnh theo ý kiến hội đồng. Các phần ký và xác nhận trong bản thảo là vùng dành để hoàn thiện, không đại diện một phê duyệt đã có.')])

REFERENCES={
'Tiếng Việt':[
('[TV1]','Nhóm D29, Báo cáo đồ án tốt nghiệp lần 2 - LingoRoad, tài liệu nhóm cung cấp, 2026. Nguồn thông tin nhóm, tên đề tài, phân công và bối cảnh dự án.'),
('[TV2]','Học viện Công nghệ Bưu chính Viễn thông, Phụ lục 3: Hình thức, quy cách và cấu trúc quyển đồ án khóa luận tốt nghiệp, kèm Quyết định số 449/QĐ-HV ngày 09/03/2026, 14 trang trong tệp được cung cấp.'),
('[TV3]','Nhóm phát triển LingoRoad, Kho mã nguồn và báo cáo thực nghiệm nội bộ, HEAD eec1ea6 cùng thay đổi cục bộ khảo sát ngày 05/12/2026. Vị trí tệp được liệt kê tại Phụ lục A.')],
'Tiếng Anh':[
('[EN1]','Council of Europe (2020), Common European Framework of Reference for Languages: Learning, Teaching, Assessment - Companion Volume, Council of Europe Publishing.', 'https://www.coe.int/en/web/common-european-framework-reference-languages/cefr-companion-volume-and-its-language-versions'),
('[EN2]','Piech, C., Bassen, J., Huang, J., Ganguli, S., Sahami, M., Guibas, L. J., Sohl-Dickstein, J. (2015), Deep Knowledge Tracing, Advances in Neural Information Processing Systems 28, pp. 505-513.', 'https://proceedings.neurips.cc/paper/2015/hash/bac9162b47c56fc8a4d2a519803d51b3-Abstract.html'),
('[EN3]','Zhang, J., Shi, X., King, I., Yeung, D.-Y. (2017), Dynamic Key-Value Memory Networks for Knowledge Tracing, WWW 2017. Bản tiền ấn phẩm arXiv:1611.08108.', 'https://arxiv.org/abs/1611.08108'),
('[EN4]','Shin, D., Shim, Y., Yu, H., Lee, S., Kim, B., Choi, Y. (2021), SAINT+: Integrating Temporal Features for EdNet Correctness Prediction, LAK 2021. DOI: 10.1145/3448139.3448188.', 'https://arxiv.org/abs/2010.12042'),
('[EN5]','Choi, Y. và cộng sự (2020), EdNet: A Large-Scale Hierarchical Dataset in Education, AIED 2020. Bản arXiv:1912.03072.', 'https://arxiv.org/abs/1912.03072')],
'Danh mục các Website tham khảo (truy cập ngày 05/12/2026)':[
('[W1]','Flutter, Architecting Flutter apps.', 'https://docs.flutter.dev/app-architecture'),
('[W2]','NestJS, Modules.', 'https://docs.nestjs.com/modules'),
('[W3]','PostgreSQL Global Development Group, PostgreSQL 16 Documentation: Range Types.', 'https://www.postgresql.org/docs/16/rangetypes.html'),
('[W4]','Microsoft Learn, Use pronunciation assessment.', 'https://learn.microsoft.com/en-us/azure/ai-services/speech-service/how-to-pronunciation-assessment')]
}

APPENDIX=sec('PHỤ LỤC',[
h('A','Đối chiếu nội dung với mã nguồn'),
tab('A.1','Bản đồ bằng chứng kỹ thuật',['Nội dung','Tệp hoặc thư mục trong kho'],[
['Kiến trúc backend','apps/backend/src/app.module.ts; apps/backend/src/modules/'],
['Lược đồ dữ liệu','apps/backend/prisma/schema.prisma'],
['CAT 3PL/EAP','apps/ml/lingoroad_ml/irt.py; cat.py'],
['Chọn câu và dự phòng','apps/backend/src/modules/placement/services/adaptive-sequencing.service.ts; modules/ml/ml-client.service.ts; modules/ml/fallbacks/in-process-cat.fallback.ts'],
['Mô phỏng CAT','apps/ml/lingoroad_ml/simulation.py; apps/ml/research/cat_simulation.py; apps/ml/reports/cat_simulation.md'],
['Mô hình KT','apps/ml/lingoroad_ml/kt/dkt.py; dkvmn.py; saint_plus.py'],
['Kết quả và trạng thái KT','apps/ml/reports/kt_results.md; apps/ml/models/manifest.json; apps/ml/lingoroad_ml/serving/kt_routes.py'],
['Lộ trình và mức Đọc','apps/backend/src/modules/planning/planning.helpers.ts; skill-level.policy.ts'],
['Thăng bậc','apps/backend/src/modules/level-up/level-up.policy.ts'],
['Ôn từ theo lô','apps/backend/src/modules/vocabulary/vocabulary-review.service.ts; vocabulary-command.service.ts'],
['Giao diện và ảnh minh họa','apps/mobile/lib/features; docs/thesis/assets/'],
['CI/CD và phiên bản',' .github/workflows/ci.yml; apps/mobile/pubspec.yaml']],[30,70]),
h('B','Nhật ký kiểm tra chọn lọc ngày 05/12/2026'),
p('Thư mục: apps/backend. Lệnh chạy Jest: node node_modules/jest/bin/jest.js --runInBand --runTestsByPath src/modules/level-up/level-up.policy.spec.ts src/modules/vocabulary/vocabulary-review.service.spec.ts. Node được lấy từ runtime của môi trường khảo sát.'),
p('Kết quả đầu ra: PASS level-up.policy.spec.ts; PASS vocabulary-review.service.spec.ts; Test Suites: 2 passed, 2 total; Tests: 32 passed, 32 total; Snapshots: 0 total; Time: 14.518 s. Đây là kiểm thử chọn lọc, không chạy toàn bộ kho.'),
p('Lệnh từ gốc kho: npm run seed:all:validate --workspace apps/backend. Đầu ra: Validated all placement, grammar, and learning seed payloads. Mã thoát: 0. Lệnh dùng chế độ kiểm định, không nạp lại dữ liệu nghiệp vụ.'),
h('C','Lưu ý tái lập thực nghiệm'),
p('CAT: lưu tệp ngân hàng đúng phiên bản, mã băm, seed, tham số dừng, số người học ảo và mã commit. Không ghi đè cat_simulation.md cũ khi chưa phân biệt một lần chạy mới. KT: lưu manifest dữ liệu, chia người học, seed, log train/validation/test, checkpoint và mô tả hai dòng SAINT+. Báo cáo kết quả mới cần giữ nguyên điều kiện so sánh hoặc giải thích rõ khác biệt.'),
p('Đánh giá AI và thiết bị: lưu phiên bản APK, thiết bị, nhà cung cấp, mô hình, cấu hình, tình trạng mạng và sự đồng ý sử dụng dữ liệu. Phân biệt mock, âm thanh tổng hợp và giọng người thật; che thông tin cá nhân và bí mật truy cập trước khi đưa vào phụ lục công khai.'),
h('D','Nội dung cần hoàn thiện trước khi nộp'),
p('Chèn phiếu phê duyệt/giao nhiệm vụ chính thức đã ký; xác nhận phân công cuối cùng; điền ngày ký thật; kiểm tra tên lớp và thông tin bìa với hồ sơ đào tạo; đóng băng commit; thay ảnh minh họa cũ nếu giao diện nghiệm thu thay đổi; cập nhật mục lục, danh mục bảng/hình và kiểm tra lại số trang sau chỉnh sửa.'),
p('Bìa cứng, màu đỏ, chữ mạ vàng và gáy được thực hiện ở khâu in đóng quyển theo mẫu PDF [TV2]. Trang lót trắng đã được dành trong bố cục. Bản Word không thay thế bước đóng quyển hoặc chữ ký phê duyệt.')])

SECTIONS=[INTRO,ASSIGN,CH1,CH2,CH3,CH4,CH5,CH6,CONCLUSION]

REFERENCES['Tiếng Anh'].extend([
('[EN6]','Baker, F. B. (2001), The Basics of Item Response Theory, 2nd ed., ERIC Clearinghouse on Assessment and Evaluation. ERIC ED458219.', 'https://eric.ed.gov/?id=ED458219'),
('[EN7]','Bock, R. D., Mislevy, R. J. (1982), Adaptive EAP Estimation of Ability in a Microcomputer Environment, Applied Psychological Measurement, 6(4), pp. 431-444. DOI: 10.1177/014662168200600405.', 'https://journals.sagepub.com/doi/10.1177/014662168200600405')])
for block in CH2['blocks']:
    if block['type']=='p' and block['text'].startswith('IRT biểu diễn xác suất'):
        block['text']=block['text'].replace('IRT biểu diễn xác suất trả lời đúng theo năng lực tiềm ẩn và đặc tính câu hỏi.', 'IRT biểu diễn xác suất trả lời đúng theo năng lực tiềm ẩn và đặc tính câu hỏi [EN6].')
    elif block['type']=='p' and block['text'].startswith('Hệ thống ước lượng năng lực'):
        block['text']=block['text'].replace('(Expected A Posteriori, EAP).','(Expected A Posteriori, EAP), một phương pháp được nghiên cứu trong đánh giá thích ứng [EN7].')

# Cut repetitive summaries and duplicated experiment details to keep chapter endings together.
CH1['blocks']=CH1['blocks'][:-2]
CH2['blocks']=CH2['blocks'][:-2]
for block in CH2['blocks']:
    if block['type']!='p': continue
    text=block['text']
    if text.startswith('Cần tách cấu hình phiên sản phẩm'):
        block['text']='Cấu hình phiên sản phẩm và cấu hình mô phỏng phải được phân biệt. Ngân hàng và độ dài ghi trong báo cáo mô phỏng không mặc nhiên là cấu hình Placement trên ứng dụng; chi tiết tái lập được trình bày ở Chương 6 [TV3].'
    elif text.startswith('Ở đây r_j'):
        block['text']='Ở đây r_j là nhãn đúng/sai, π_k là xác suất hậu nghiệm và SE là mức phân tán hậu nghiệm. Ước lượng phụ thuộc tiên nghiệm, ngân hàng và mô hình câu hỏi; SE nhỏ chưa xác nhận độ chính xác ngoài mẫu.'
    elif text.startswith('Đầu chuỗi sử dụng mã START'):
        block['text']='Đầu chuỗi dùng mã START; các vị trí đệm được loại khỏi hàm mất mát và chỉ số. Kiểm thử nhân quả cần xác nhận dự đoán tại t không thay đổi khi chỉ sửa nhãn chưa quan sát ở t hoặc sau t; phép thử này chưa đánh giá chất lượng dự đoán.'
    elif text.startswith('Với phản hồi sinh bởi mô hình'):
        block['text']='Đầu vào LLM gồm đề bài và bài làm phải được tách khỏi chỉ dẫn hệ thống. Giải thích cần bám ngữ liệu; lỗi nhà cung cấp cần được ghi thành trạng thái lỗi thay vì điểm năng lực bằng không. Độ phù hợp sư phạm còn cần đối chiếu độc lập.'

# The AI input/error handling discussion is already developed in Chapter 5.
CH2['blocks']=[b for b in CH2['blocks'] if not (b['type']=='p' and b.get('text','').startswith('Đầu vào LLM gồm'))]
for block in CH4['blocks']:
    if block['type']=='figure' and block['number']=='4.1':
        block['asset']='architecture-reviewed.png'
        block['caption']='Kiến trúc các thành phần theo mã nguồn khảo sát'
        block['source']='Nguồn: Tổng hợp từ app.module.ts, schema.prisma, manifest mô hình và luồng ứng dụng [TV3].'
