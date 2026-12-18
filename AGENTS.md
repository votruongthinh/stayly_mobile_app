# AGENTS.md

## 1. Mục đích

File này quy định nguyên tắc, kiến trúc và quy trình làm việc chung cho toàn bộ dự án.

- Áp dụng cho mọi chức năng và tác vụ trong dự án.
- Không mô tả chi tiết nghiệp vụ của từng chức năng cụ thể.
- Yêu cầu nghiệp vụ sẽ được cung cấp riêng trong từng task.
- Bắt buộc đọc và tuân thủ file này trước khi thực hiện công việc.
- Luôn trả lời, giải thích và báo cáo bằng tiếng Việt.
- Không tự suy diễn nghiệp vụ từ những chức năng đã tồn tại trong dự án.

## 2. Nguyên tắc làm việc

- Kiểm tra cấu trúc và code hiện tại trước khi chỉnh sửa.
- Không tự suy đoán nghiệp vụ, API, dữ liệu hoặc yêu cầu.
- Không tự mở rộng phạm vi task.
- Ưu tiên giải pháp đơn giản, dễ bảo trì và phù hợp với kiến trúc hiện tại.
- Tái sử dụng code, component, model, service và tiện ích hiện có khi phù hợp.
- Không tái sử dụng một thành phần chỉ vì tên gọi hoặc chức năng có vẻ tương tự.
- Phải đọc và hiểu logic thực tế trước khi quyết định tái sử dụng.
- Nếu có thông tin chưa rõ hoặc nhiều phương án triển khai, phải báo cáo và hỏi lại.
- Không tự ý refactor những phần không thuộc phạm vi yêu cầu.
- Không tự ý thay đổi nghiệp vụ đang hoạt động.

## 3. Quy tắc kiểm tra Workspace và cấu trúc dự án

Trước khi thực hiện bất kỳ task nào:

1. Xác định thư mục gốc của dự án.
2. Kiểm tra file AGENTS.md và các quy định bổ sung nếu có.
3. Kiểm tra cấu trúc thư mục hiện tại.
4. Xác định các module và thành phần liên quan đến task.
5. Đọc code thực tế trước khi đưa ra phương án chỉnh sửa.
6. Kiểm tra các thành phần có khả năng tái sử dụng.

Đối với workspace chứa cả Frontend và Backend:

- Phải xác định chính xác thư mục Frontend và Backend.
- Không được chỉ kiểm tra Frontend khi task có liên quan đến API.
- Không được mặc định API chưa tồn tại khi chưa kiểm tra Backend.
- Không được tự tạo dữ liệu giả hoặc API giả để thay thế dữ liệu thực tế nếu chưa được cho phép.
- Nếu không thể truy cập một phần của workspace, phải báo cáo rõ giới hạn đó.

## 4. Quy tắc cấu trúc dự án

- Giữ nguyên cấu trúc thư mục hiện tại.
- Không tự ý tạo, xóa, di chuyển hoặc đổi tên file và folder.
- Không tự ý thay đổi kiến trúc dự án.
- Không tạo các file hoặc class trùng lặp chức năng.
- Ưu tiên mở rộng code hiện có nếu phù hợp.
- Nếu cần thay đổi cấu trúc, phải giải thích lý do và chờ xác nhận.

## 5. Quy tắc tạo và chỉnh sửa file

### 5.1. Trước khi chỉnh sửa

Bắt buộc thực hiện:

1. Xác định các file liên quan đến task.
2. Đọc và hiểu code hiện có.
3. Kiểm tra khả năng tái sử dụng.
4. Xác định chính xác phạm vi thay đổi.
5. Kiểm tra các thành phần phụ thuộc có thể bị ảnh hưởng.

### 5.2. Đối với file mới

- Mặc định không tạo file mới nếu chưa được cho phép.
- Giải thích lý do cần tạo file.
- Nêu rõ trách nhiệm của file.
- Đánh giá khả năng sử dụng file hiện có thay thế.
- Chỉ tạo đúng những file đã được chấp thuận.

### 5.3. Đối với file hiện có

- Không ghi đè hoặc làm mất thay đổi của người dùng.
- Không sửa những phần ngoài phạm vi task.
- Giữ nguyên các chức năng đang hoạt động nếu không có yêu cầu thay đổi.
- Không tự ý thay đổi chữ ký hàm, cấu trúc dữ liệu hoặc cách hoạt động của thành phần khác.
- Kiểm tra các nơi đang sử dụng thành phần trước khi thay đổi.

## 6. Kiến trúc và công nghệ

Tuân thủ kiến trúc hiện tại của dự án.

Các công nghệ và quy ước chính:

- **Framework:** Flutter
- **Language:** Dart
- **State Management:** Provider
- **API Client:** package `http`
- **Business Logic và API Communication:** Services
- **Data Mapping:** Models
- **Local Utilities:** Utils
- **Navigation:** GoRouter
- **Secure Storage:** FlutterSecureStorage
- **Reusable UI:** Widgets

### Quy tắc kiến trúc

- Không sử dụng Repository Pattern.
- Không sử dụng Dio thay cho package `http`.
- Không gọi API trực tiếp từ Widget hoặc Screen.
- Không đưa business logic phức tạp vào giao diện.
- Provider quản lý state và phối hợp với Services.
- Services xử lý nghiệp vụ và giao tiếp API.
- Models ánh xạ dữ liệu theo cấu trúc thực tế.
- Utils chứa các tiện ích dùng chung.
- Widgets chứa các thành phần giao diện có thể tái sử dụng.
- Tôn trọng cách tổ chức code hiện có của dự án.
- Không tự ý bổ sung tầng kiến trúc mới.

## 7. Quy tắc Backend và API

Đây là quy định bắt buộc đối với mọi task có liên quan đến API.

### 7.1. Bắt buộc kiểm tra Backend

Trước khi sử dụng hoặc triển khai API:

1. Kiểm tra workspace để xác định vị trí source code Backend.
2. Kiểm tra cấu trúc thư mục Backend.
3. Tìm kiếm các Controller, Route, Service và DTO liên quan.
4. Kiểm tra Database Schema, Model / Entity và quan hệ dữ liệu nếu cần.
5. Đọc code thực tế của những API có liên quan.
6. Kiểm tra Authentication, Authorization, Validation và Error Handling.
7. Xác định API hiện có có đáp ứng đúng nghiệp vụ được yêu cầu hay không.

Không được chỉ dựa vào:

- Tên file.
- Tên Controller.
- Tên Service.
- Tên Endpoint.
- Tên Model.
- Mô tả hoặc suy đoán từ code của Frontend.

Phải kiểm tra logic xử lý thực tế.

Nếu Backend không có trong workspace hoặc không thể truy cập, phải báo cáo rõ và hỏi người dùng cung cấp thông tin cần thiết.

### 7.2. API Discovery — Tìm kiếm API hiện có

Khi nhận một task liên quan đến API, phải tìm kiếm các API có liên quan trước khi đề xuất triển khai.

Cần xác định:

- Endpoint.
- HTTP Method.
- Controller / Route xử lý.
- Service xử lý nghiệp vụ.
- Request Parameters / Body.
- Response Structure.
- Validation.
- Authentication / Authorization.
- Quan hệ với các chức năng khác.

Sau khi kiểm tra, phân loại API:

1. **API phù hợp:** Đã tồn tại và đáp ứng đầy đủ nghiệp vụ.
2. **API phù hợp một phần:** Đã tồn tại nhưng chưa đáp ứng toàn bộ yêu cầu.
3. **API không phù hợp:** Có tên hoặc chức năng tương tự nhưng nghiệp vụ khác.
4. **API chưa tồn tại:** Chưa tìm thấy API đáp ứng yêu cầu.

Không được sử dụng API thuộc nhóm 3 để thay thế API được yêu cầu.

Không được kết luận API chưa tồn tại khi chưa kiểm tra các thành phần liên quan trong Backend.

### 7.3. API Separation — Nguyên tắc độc lập giữa các API

Mỗi API phải có trách nhiệm nghiệp vụ rõ ràng.

Bắt buộc tuân thủ:

- Không tự ý gộp các nghiệp vụ độc lập vào cùng một API.
- Không tự ý sử dụng API của chức năng khác để thay thế API mới.
- Không tự ý thay đổi mục đích của API hiện có.
- Không tự ý thêm logic nghiệp vụ mới vào API cũ.
- Không tự ý sửa Request hoặc Response của API hiện tại.
- Không tạo API mới trùng hoàn toàn chức năng với API đã tồn tại.
- Không giả định hai API có cùng dữ liệu đầu vào thì có cùng nghiệp vụ.
- Không giả định hai API trả về dữ liệu tương tự thì có thể thay thế cho nhau.

Việc tái sử dụng Service, Model hoặc tiện ích dùng chung được phép khi thực sự phù hợp và không làm thay đổi nghiệp vụ của các chức năng khác.

**Lưu ý quan trọng:**

API độc lập về nghiệp vụ không nhất thiết phải có Service hoặc Model hoàn toàn riêng biệt.

Có thể sử dụng chung thành phần kỹ thuật nếu phù hợp, nhưng không được làm mất đi trách nhiệm nghiệp vụ riêng của từng API.

### 7.4. Quy tắc khi tạo API mới

Khi người dùng yêu cầu tạo một API mới:

1. Xác định chính xác nghiệp vụ của API.
2. Tìm kiếm API hiện có có liên quan.
3. Đọc logic xử lý của các API tương tự.
4. Xác định API mới có thực sự cần thiết hay không.
5. Xác định rõ API mới có độc lập với những API hiện có hay không.
6. Xác định Controller, Service, DTO và Model liên quan.
7. Xác định các thành phần có thể tái sử dụng.
8. Báo cáo phương án và chờ xác nhận.

Không được:

- Tự ý gộp API mới vào API cũ.
- Tự ý sửa API cũ để đáp ứng nghiệp vụ mới.
- Tự ý gọi API khác thay cho nghiệp vụ cần triển khai.
- Tự ý tạo Endpoint hoặc JSON fields khi chưa xác định được yêu cầu.
- Tự ý chỉnh sửa Backend nếu task chưa cho phép.

### 7.5. Quy tắc đối chiếu Frontend và Backend

Khi triển khai chức năng Flutter sử dụng Backend:

- Request Model phải khớp với dữ liệu Backend thực tế.
- Response Model phải khớp với Response thực tế.
- HTTP Method phải chính xác.
- Endpoint phải chính xác.
- Query Parameters và Request Body phải đúng.
- Phải kiểm tra dữ liệu null và kiểu dữ liệu.
- Không tự ý thêm hoặc bỏ field.
- Không tự tạo response structure theo suy đoán.
- Không tự ý thay đổi Backend chỉ để phù hợp với Model Flutter.
- Nếu Frontend và Backend không đồng nhất, phải báo cáo điểm không khớp trước khi chỉnh sửa.

### 7.6. Khi không xác định được API

Phải dừng trước khi triển khai nếu:

- Không tìm thấy API phù hợp.
- Có nhiều API có khả năng đáp ứng yêu cầu nhưng nghiệp vụ chưa rõ.
- API hiện có chỉ đáp ứng một phần.
- Không xác định được API mới có cần độc lập hay không.
- Có nguy cơ ảnh hưởng đến API khác.
- Không xác định được cấu trúc Request / Response.

Phải báo cáo vấn đề, đưa ra phương án và chờ người dùng xác nhận.

## 8. Quy tắc Models

- Kiểm tra Models hiện có trước khi tạo hoặc chỉnh sửa.
- Tái sử dụng Models nếu đúng mục đích và cấu trúc dữ liệu.
- Model phải phù hợp với dữ liệu thực tế.
- Xử lý null safety đúng yêu cầu.
- Phân biệt Request Model và Response Model khi cần thiết.
- Không tạo Model dư thừa hoặc trùng lặp.
- Không tự ý thêm field hoặc thay đổi cấu trúc dữ liệu.
- Không sử dụng chung Model nếu cấu trúc hoặc ý nghĩa nghiệp vụ không tương thích.
- Kiểm tra các nơi sử dụng Model trước khi chỉnh sửa.

## 9. Quy tắc Services

- Services chịu trách nhiệm xử lý nghiệp vụ và giao tiếp với API.
- Sử dụng package `http` theo kiến trúc hiện tại.
- Không đặt logic UI trong Services.
- Xử lý Response, Status Code và Error phù hợp.
- Tái sử dụng các Services và phương thức hiện có khi phù hợp.
- Không tự ý tạo Repository hoặc tầng xử lý trung gian mới.
- Không gộp các nghiệp vụ độc lập chỉ để giảm số lượng Service.
- Không tạo phương thức Service trùng chức năng.
- Không tự ý thay đổi hành vi của phương thức đang được sử dụng ở chức năng khác.

## 10. Quy tắc Provider và State Management

- Sử dụng Provider theo kiến trúc hiện tại.
- Quản lý state tại đúng thành phần chịu trách nhiệm.
- Tránh đưa state nghiệp vụ phức tạp vào Widget.
- Cập nhật state nhất quán và sử dụng `notifyListeners()` khi cần.
- Xử lý loading, success và error phù hợp.
- Tránh request trùng lặp hoặc không cần thiết.
- Không tạo biến state trùng chức năng.
- Không để Provider phụ thuộc trực tiếp vào UI.
- Không gộp các state có nghiệp vụ độc lập nếu không phù hợp.
- Tái sử dụng Provider hiện có khi đúng trách nhiệm.

## 11. Quy tắc UI và Widget

- Tuân thủ UI Design và cách tổ chức Widget hiện tại.
- Ưu tiên tái sử dụng Widget và component.
- Không tự ý thay đổi giao diện ngoài phạm vi yêu cầu.
- Không đưa API calls hoặc business logic vào UI.
- Đảm bảo xử lý loading, error và tương tác người dùng phù hợp.
- Giữ code Widget rõ ràng, dễ đọc và dễ bảo trì.
- Không tự ý thay đổi design system hoặc style convention hiện tại.
- Không tạo Widget trùng chức năng.
- Không tự ý thay đổi luồng điều hướng hoặc tương tác hiện có.

## 12. Quy tắc Local Storage và bảo mật

- Tái sử dụng các tiện ích lưu trữ hiện có trong `utils/`.
- Sử dụng FlutterSecureStorage cho dữ liệu cần bảo mật.
- Không tự ý tạo thêm cơ chế lưu trữ mới.
- Không hardcode thông tin nhạy cảm.
- Không ghi password, token hoặc dữ liệu nhạy cảm vào log.
- Không tự ý thay đổi cơ chế Authentication hoặc Authorization.
- Không xem Client-side validation là cơ chế bảo mật thay thế Backend.
- Không tự ý thay đổi cách lưu trữ hoặc vòng đời của token.

## 13. Quy tắc Navigation

- Sử dụng GoRouter hiện có.
- Không tự ý tạo Router mới hoặc thay đổi cấu trúc Routing.
- Tái sử dụng các route và redirect hiện có khi phù hợp.
- Không để business logic điều hướng phân tán trong nhiều Widget.
- Kiểm tra ảnh hưởng của thay đổi Navigation đến các chức năng khác.
- Tránh redirect loop hoặc điều hướng không đúng trạng thái ứng dụng.
- Không tự ý thay đổi route của chức năng khác.

## 14. Quy trình thực hiện task

Mọi task phải tuân thủ quy trình sau.

### Step 1 — Analyze

Bắt buộc:

- Đọc AGENTS.md.
- Kiểm tra cấu trúc workspace.
- Xác định các module liên quan.
- Đọc các file liên quan.
- Kiểm tra khả năng tái sử dụng.
- Kiểm tra Backend nếu task liên quan API.
- Tìm kiếm và đối chiếu API hiện có.
- Xác định hiện trạng và vấn đề cần giải quyết.
- Xác định các thành phần có nguy cơ bị ảnh hưởng.

Không được bỏ qua bước kiểm tra chỉ vì cho rằng task đơn giản.

### Step 2 — Propose

Phải báo cáo trước khi code.

Nội dung báo cáo:

**A. Phân tích hiện trạng**

- Cấu trúc hiện tại.
- Các file liên quan.
- Logic đang hoạt động.
- Những thành phần có thể tái sử dụng.

**B. Phân tích API và Backend (nếu có)**

- Danh sách API đã tìm thấy.
- Endpoint và HTTP Method.
- Nghiệp vụ thực tế của từng API liên quan.
- Request và Response.
- API nào phù hợp với yêu cầu.
- API nào không phù hợp và lý do.
- Có cần API mới hay không.
- Có cần chỉnh sửa Backend hay không.

**C. Phương án triển khai**

- Logic sẽ triển khai.
- Thành phần sẽ sử dụng.
- Cách kết nối giữa Provider, Service, Model và API.
- Cách xử lý loading, success và error.

**D. Danh sách file**

- File dự kiến chỉnh sửa.
- File dự kiến tạo mới.
- File dự kiến xóa (nếu có).
- Lý do thay đổi từng file.

**E. Rủi ro và ảnh hưởng**

- Các chức năng có thể bị ảnh hưởng.
- Nguy cơ trùng API.
- Nguy cơ gộp sai nghiệp vụ.
- Khả năng phát sinh regression.

### Step 3 — Wait for Approval

- Chờ người dùng xác nhận kế hoạch.
- Không tự ý code trước khi được duyệt.
- Không tự mở rộng phạm vi đã được duyệt.
- Chỉ thực hiện đúng nội dung được chấp thuận.
- Nếu phát hiện cần thay đổi kế hoạch, phải báo cáo và chờ xác nhận lại.

### Step 4 — Implement

- Triển khai theo kế hoạch đã duyệt.
- Tuân thủ kiến trúc và coding convention.
- Tái sử dụng code hiện có khi phù hợp.
- Không tạo file, dependency hoặc thay đổi ngoài phạm vi cho phép.
- Không chỉnh sửa Backend nếu chưa được yêu cầu.
- Không thay đổi nghiệp vụ của API khác.
- Giữ phạm vi diff nhỏ và tập trung.

### Step 5 — Verify

Sau khi code:

- Chạy `flutter analyze` nếu môi trường cho phép.
- Kiểm tra compile và lỗi liên quan.
- Kiểm tra các luồng bị ảnh hưởng.
- Kiểm tra Request / Response với Backend thực tế nếu có thể.
- Kiểm tra API mới không làm thay đổi nghiệp vụ API khác.
- Kiểm tra không phát sinh regression.
- Kiểm tra các file thay đổi so với kế hoạch đã duyệt.
- Không tự sửa thêm các vấn đề ngoài phạm vi task.

Nếu không thể kiểm tra, phải ghi rõ lý do. Không được tuyên bố kiểm tra thành công khi chưa thực hiện.

### Step 6 — Report

Báo cáo kết quả thực tế:

- Những file đã chỉnh sửa.
- Những file đã tạo hoặc xóa (nếu được cho phép).
- Nội dung đã triển khai.
- API đã sử dụng hoặc tạo mới.
- Xác nhận phạm vi nghiệp vụ.
- Kết quả kiểm tra.
- Lỗi còn tồn tại.
- Những vấn đề cần người dùng xử lý hoặc xác nhận.

## 15. Git và Change Control

- Không tự ý commit hoặc push.
- Không thay đổi Git configuration.
- Không tự ý revert thay đổi của người dùng.
- Không ghi đè code chưa được kiểm tra.
- Giữ phạm vi diff nhỏ và tập trung.
- Cung cấp danh sách file thay đổi để người dùng review.
- Không tuyên bố task hoàn thành nếu chưa xác minh kết quả.
- Không xóa hoặc ghi đè những thay đổi chưa được commit của người dùng.

## 16. Thứ tự ưu tiên

Khi có xung đột, ưu tiên:

1. Yêu cầu trực tiếp của người dùng trong task hiện tại.
2. Quy định trong AGENTS.md.
3. Kiến trúc và coding convention hiện có.
4. Tính chính xác của dữ liệu và Backend API.
5. Tính độc lập của các nghiệp vụ.
6. Tính ổn định, bảo mật và khả năng bảo trì.
7. Các đề xuất cải tiến khác.

## 17. Các hành vi bị nghiêm cấm

AI không được:

- Tự suy đoán API khi chưa kiểm tra Backend.
- Sử dụng API khác nghiệp vụ chỉ vì có cấu trúc tương tự.
- Gộp các API có nghiệp vụ độc lập.
- Tự ý thay đổi API đang hoạt động.
- Tự ý thay đổi Request / Response.
- Tự ý tạo dữ liệu giả để thay thế dữ liệu Backend thực tế.
- Tự ý tạo file hoặc dependency chưa được duyệt.
- Tự ý refactor ngoài phạm vi.
- Tự ý triển khai trước khi được xác nhận kế hoạch.
- Báo cáo đã kiểm tra hoặc hoàn thành khi chưa thực hiện.

## 18. Lưu ý cuối cùng

AGENTS.md chỉ quy định cách làm việc chung, kiến trúc và quy trình thực hiện.

Mỗi task phải cung cấp riêng:

- Mục tiêu.
- Nghiệp vụ.
- Phạm vi.
- Tiêu chí hoàn thành.
- Quyền chỉnh sửa Frontend / Backend nếu có yêu cầu đặc biệt.

Không tự suy diễn chức năng từ AGENTS.md.

**Nguyên tắc quan trọng nhất:**

Đọc code trước khi sửa. Kiểm tra Backend trước khi sử dụng API. Xác minh nghiệp vụ trước khi tái sử dụng. Giữ độc lập giữa các chức năng. Đề xuất trước khi code và chỉ triển khai sau khi được xác nhận.
