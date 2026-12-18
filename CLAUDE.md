CLAUDE.md --- Quy chuẩn phát triển dự án Stayly
Phạm vi: Tài liệu này hợp nhất quy chuẩn Backend và Mobile của
Stayly, dùng làm hướng dẫn chung cho Claude Code khi làm việc trong
workspace chứa Backend (airbnb_backend) và ứng dụng Flutter
(app_stayly).

Nguyên tắc cốt lõi: Đọc code thực tế trước khi sửa; kiểm tra
Backend trước khi sử dụng API; xác minh nghiệp vụ trước khi tái sử
dụng; đề xuất kế hoạch trước khi code; chỉ triển khai sau khi người
dùng xác nhận.

1. Mục đích và phạm vi

- Áp dụng cho mọi tác vụ phát triển, sửa lỗi, bảo trì và tích hợp chức
  năng trong dự án Stayly.
- Tài liệu này quy định cách làm việc, kiến trúc và quy chuẩn kỹ thuật
  chung; không thay thế yêu cầu nghiệp vụ cụ thể của từng task.
- Yêu cầu nghiệp vụ, phạm vi và tiêu chí hoàn thành phải được xác định
  riêng trong từng task.
- Bắt buộc đọc và tuân thủ tài liệu này trước khi thực hiện công việc.
- Luôn giải thích, trao đổi và báo cáo bằng tiếng Việt có dấu.
- Không tự suy diễn nghiệp vụ từ những chức năng đã tồn tại.
- Không tự ý thêm, xóa hoặc thay đổi trường dữ liệu, API, cấu trúc
  database hay nghiệp vụ.

2. Cấu trúc workspace và thành phần dự án
   Workspace có thể chứa Backend và Mobile. Trước khi làm việc, phải xác
   định chính xác thư mục gốc và vị trí của từng phần.
   2.1. Backend

- Tên dự án: airbnb_backend
- Công nghệ: NestJS 11, TypeScript 5, Prisma 7, MySQL.
- Database workflow: Database-First.
- Authentication: JWT.
- Validation: class-validator, class-transformer.
- Upload ảnh: Multer memoryStorage.
- Lưu trữ ảnh: Cloudinary.
- Response: ResponseSuccessInterceptor.
- API Prefix: /api.
  Cấu trúc Backend hiện được quy định:
  airbnb_backend/
  ├── prisma/
  │ └── schema.prisma
  ├── database/
  │ └── sql/
  ├── src/
  │ ├── main.ts
  │ ├── app.module.ts
  │ ├── common/
  │ │ ├── constant/
  │ │ ├── decorator/
  │ │ ├── guard/
  │ │ ├── interceptor/
  │ │ ├── multer/
  │ │ ├── helpers/
  │ │ │ ├── booking-query/
  │ │ │ ├── host-request-query/
  │ │ │ ├── location-query/
  │ │ │ ├── room-query/
  │ │ │ └── user-query/
  │ │ └── types/
  │ ├── modules-system/
  │ │ ├── prisma/
  │ │ │ └── generated/prisma/
  │ │ └── token/
  │ └── modules-api/
  │ ├── auth/
  │ ├── users/
  │ ├── location/
  │ ├── room/
  │ ├── bookings/
  │ ├── comments/
  │ ├── host-request/
  │ ├── payments/
  │ └── notifications/
  └── ...
  Lưu ý Backend:
- Prisma Client được sinh tại
  src/modules-system/prisma/generated/prisma.
- Không tạo thư mục prisma/migrations/.
- database/sql/ chỉ dùng lưu tài liệu và câu lệnh SQL nếu cần, không
  phải Prisma Migration.
- Không tự ý thay đổi cấu trúc thư mục hiện có.
  2.2. Mobile
  Công nghệ và kiến trúc Mobile:
- Framework: Flutter.
- Ngôn ngữ: Dart.
- State Management: Provider.
- API Client: package http.
- Business Logic và API Communication: Services.
- Data Mapping: Models.
- Local Utilities: Utils.
- Navigation: GoRouter.
- Secure Storage: FlutterSecureStorage.
- Reusable UI: Widgets.
  Quy tắc kiến trúc Mobile:
- Không sử dụng Repository Pattern.
- Không sử dụng Dio thay cho package http.
- Không gọi API trực tiếp từ Widget hoặc Screen.
- Không đưa business logic phức tạp vào giao diện.
- Provider quản lý state và phối hợp với Services.
- Services xử lý nghiệp vụ và giao tiếp API.
- Models ánh xạ dữ liệu theo cấu trúc thực tế.
- Utils chứa tiện ích dùng chung.
- Widgets chứa thành phần giao diện có thể tái sử dụng.
- Tôn trọng cách tổ chức code hiện có; không tự ý bổ sung tầng kiến
  trúc mới.

3. Nguyên tắc làm việc chung
1. Kiểm tra trước khi code: Đọc cấu trúc workspace, file liên quan
   và logic thực tế trước khi đề xuất thay đổi.
1. Đúng phạm vi: Chỉ xử lý yêu cầu được giao; không tự mở rộng task
   hoặc refactor lan man.
1. Giữ kiến trúc hiện tại: Ưu tiên cách tổ chức và quy ước đang
   được sử dụng.
1. Tái sử dụng có kiểm chứng: Chỉ tái sử dụng code, component,
   model, service hoặc tiện ích sau khi đã đọc và xác minh đúng trách
   nhiệm, dữ liệu và nghiệp vụ. Không tái sử dụng chỉ vì tên gọi hoặc
   chức năng có vẻ tương tự.
1. Bảo toàn chức năng và dữ liệu: Không làm mất thay đổi của người
   dùng, không phá vỡ chức năng đang hoạt động và tôn trọng Soft
   Delete.
1. Không tự cài thư viện/dependency: Chỉ cài thêm npm packages hoặc
   dependency khác khi thực sự cần thiết và được người dùng đồng ý.
1. Không tự suy đoán: Nếu thiếu thông tin, phát hiện xung đột hoặc
   có nhiều phương án, phải báo cáo và hỏi lại.
1. Không tự ý thay đổi cấu trúc: Không tạo, xóa, di chuyển hoặc đổi
   tên file/folder, class, API hay tầng kiến trúc nếu chưa được chấp
   thuận.
1. Không tự ý triển khai: Phải trình bày kế hoạch và chờ người dùng
   xác nhận trước khi chỉnh sửa code.
1. Không tự ý thay đổi nghiệp vụ: Giữ nguyên hành vi đang hoạt động
   nếu task không yêu cầu thay đổi.
1. Quy tắc kiểm tra workspace và file
   Trước mọi task:
1. Xác định thư mục gốc của dự án.
1. Đọc CLAUDE.md và các quy định bổ sung trong workspace nếu có.
1. Xác định chính xác thư mục Backend và Mobile.
1. Kiểm tra cấu trúc thư mục hiện tại.
1. Xác định module và thành phần liên quan.
1. Đọc code thực tế của các file liên quan.
1. Kiểm tra các thành phần phụ thuộc và nơi đang sử dụng chúng.
1. Kiểm tra khả năng tái sử dụng.
1. Xác định phạm vi thay đổi và nguy cơ ảnh hưởng.
   Đối với task liên quan API:

- Không được chỉ kiểm tra Mobile mà bỏ qua Backend.
- Không được mặc định API chưa tồn tại khi chưa kiểm tra Backend.
- Không được tạo dữ liệu giả hoặc API giả để thay thế dữ liệu thực tế
  nếu chưa được cho phép.
- Nếu Backend không có trong workspace hoặc không thể truy cập, phải
  báo cáo rõ giới hạn và hỏi người dùng cung cấp thông tin cần thiết.
  Đối với file hiện có:
- Không ghi đè hoặc làm mất thay đổi của người dùng.
- Không sửa phần ngoài phạm vi task.
- Không tự ý thay đổi chữ ký hàm, cấu trúc dữ liệu hoặc cách hoạt động
  của thành phần khác.
- Kiểm tra các nơi đang sử dụng thành phần trước khi chỉnh sửa.
  Đối với file mới:
- Mặc định không tạo file mới nếu chưa được cho phép.
- Trước khi đề xuất tạo file, nêu lý do, trách nhiệm của file và khả
  năng dùng file hiện có thay thế.
- Chỉ tạo đúng những file đã được chấp thuận.

5. Quy tắc Backend
   5.1. Database và Prisma --- Database-First
   MySQL là nguồn dữ liệu chính thức. Prisma dùng để đồng bộ cấu trúc MySQL
   và sinh Prisma Client.

Bắt buộc:

- Không sử dụng Prisma Migration dưới mọi hình thức.
- Không tự ý chỉnh sửa schema.prisma để thêm bảng hoặc cột khi MySQL
  chưa được cập nhật.
- Luôn kiểm tra tên bảng, tên cột, kiểu dữ liệu, chữ hoa/thường, dấu
  gạch dưới và quan hệ thực tế.
- Không tự ý thêm, xóa hoặc đổi tên Field.
- Không tự ý thay đổi kiểu dữ liệu hoặc quan hệ khóa ngoại.
  Khi cần thêm hoặc sửa bảng/cột, thực hiện theo thứ tự:

1. Kiểm tra cấu trúc database hiện tại.
2. Phân tích bảng, cột, khóa chính, khóa ngoại và quan hệ liên quan.
3. Đề xuất câu lệnh SQL và giải thích ảnh hưởng.
4. Chờ người dùng xác nhận.
5. Thực hiện SQL trực tiếp trên MySQL bằng MySQL Workbench, DBeaver
   hoặc công cụ tương đương sau khi được duyệt.
6. Chạy lệnh đồng bộ Prisma:
   npm run prisma
   Lệnh trên thực hiện:
   npx prisma db pull
   npx prisma generate
7. Kiểm tra lại prisma/schema.prisma.
8. Cập nhật DTO, Service, Controller và các thành phần liên quan.
   Các lệnh được phép:
   npx prisma db pull
   npx prisma generate
   npm run prisma
   Các lệnh nghiêm cấm:
   npx prisma migrate dev
   npx prisma migrate deploy
   npx prisma migrate reset
   npx prisma migrate resolve
   Không tạo hoặc quản lý thư mục prisma/migrations/.
   5.2. Authentication và phân quyền
   JWT được đọc từ Cookie req.cookies.accessToken hoặc Header
   Authorization: Bearer <token>.

Global Guards được đăng ký trong app.module.ts.
Role ID Vai trò Quyền hạn
1 ADMIN Quản trị hệ thống, quản
lý địa điểm, duyệt
phòng, quản lý Host

2 USER Xem phòng, đặt phòng,
bình luận, gửi yêu cầu
làm Host
3 HOST Tạo phòng, quản lý
phòng của mình, quản lý
lịch đặt
Quy tắc:

- ProtectGuard: Kiểm tra JWT và gán thông tin người dùng vào
  req.user.
- RolesGuard: Kiểm tra quyền theo roleId.
- @Public(): Cho phép truy cập không cần đăng nhập.
- Roles(...): Giới hạn quyền truy cập.
- @User(): Lấy thông tin người dùng đang đăng nhập.
- Không lấy userId từ Body để xác định người đang đăng nhập.
- Sử dụng user.userId và user.roleId từ @User().
- Thao tác nhạy cảm phải kiểm tra quyền sở hữu tài nguyên.
- API Admin và Host phải có kiểm tra phân quyền phù hợp.
  Ví dụ:
  @Get()
  @Public()
  findAll() {
  return this.roomService.findAll();
  }

@Post()
@Roles(3)
create(
@Body() body: RoomDto,
@User() user: AuthUser,
) {
return this.roomService.create(body, user);
}
5.3. Controller và Service
Controller chỉ chịu trách nhiệm:

- Khai báo API và HTTP Method.
- Nhận dữ liệu từ Param, Query, Body.
- Sử dụng DTO và Pipes để kiểm tra dữ liệu.
- Áp dụng Decorator phân quyền.
- Nhận file upload và gọi Service tương ứng.
- Trả kết quả từ Service.
  Không viết nghiệp vụ hoặc truy vấn Prisma trực tiếp trong Controller.

Service chịu trách nhiệm:

- Xử lý toàn bộ nghiệp vụ.
- Inject PrismaService qua Constructor.
- Kiểm tra dữ liệu tồn tại trước khi thao tác.
- Kiểm tra quyền sở hữu và điều kiện nghiệp vụ.
- Xử lý quan hệ giữa các bảng.
- Sử dụng Prisma Transaction khi một nghiệp vụ cần nhiều thao tác
  database phải đảm bảo tính nhất quán.
- Xử lý Soft Delete.
- Xử lý upload và xóa ảnh Cloudinary khi cần thiết.
  5.4. DTO và Validation
- Sử dụng class-validator để kiểm tra dữ liệu.
- Global ValidationPipe sử dụng transform: true, whitelist: true.
- Dữ liệu multipart/form-data: số dùng @Type(() => Number);
  Boolean dùng @Transform; chuỗi dùng @IsString() và validator phù
  hợp.
- Update DTO sử dụng PartialType khi phù hợp.
- Không tự ý cho phép cập nhật trường nhạy cảm hoặc trường hệ thống.
- Có DTO riêng cho phân trang và lọc dữ liệu.
- Tận dụng Query Helpers trong src/common/helpers/.
- Không đưa logic xây dựng query phức tạp vào Controller.
  Ví dụ:
  @IsString()
  @IsNotEmpty()
  tenPhong: string;

@IsOptional()
@Type(() => Number)
@IsInt()
khach?: number;

@IsOptional()
@Transform(({ value }) => value === true || value === 'true')
@IsBoolean()
wifi?: boolean;

export class UpdateRoomDto extends PartialType(RoomDto) {}
5.5. Phân trang và truy vấn
Mặc định:

- page = 1
- pageSize = 5 hoặc 10, tùy API hiện có.
- skip = (page - 1) \* pageSize
- take = pageSize
  Response phân trang theo cấu trúc API hiện có; ví dụ:
  return {
  message: 'Lấy danh sách thành công',
  totalItem,
  totalPage: Math.ceil(totalItem / pageSize),
  page,
  pageSize,
  items,
  };
  Với Model thực tế có trường isDeleted, khi truy vấn danh sách phải áp
  dụng điều kiện:
  where: {
  isDeleted: false,
  }
  Chỉ áp dụng điều kiện này cho Model thực tế có trường isDeleted. Không
  tự ý thay đổi cấu trúc response API đang được Frontend sử dụng.
  5.6. Soft Delete và bảo toàn dữ liệu
- Ưu tiên Soft Delete đối với bảng nghiệp vụ có hỗ trợ.
- Khi xóa mềm, cập nhật isDeleted, deletedAt, deletedBy theo cấu
  trúc thực tế.
- Khi lấy danh sách, loại bỏ dữ liệu đã xóa mềm.
- Khi cập nhật hoặc xóa, phải kiểm tra bản ghi tồn tại.
- Không sử dụng prisma.model.delete() nếu chưa được xác nhận nghiệp
  vụ cho phép Hard Delete.
- Không xóa dữ liệu liên quan khi chưa kiểm tra khóa ngoại và ảnh
  hưởng đến bảng khác.
  5.7. Upload và quản lý hình ảnh
  Dự án sử dụng Multer memoryStorage, Cloudinary SDK và cấu hình upload
  tại src/common/multer/.

Quy trình:

1. Kiểm tra file đầu vào.
2. Kiểm tra định dạng và dung lượng ảnh.
3. Upload ảnh lên Cloudinary.
4. Lưu URL ảnh vào database.
5. Liên kết ảnh với bản ghi nghiệp vụ theo đúng quan hệ database.
6. Khi thay thế ảnh, cập nhật database thành công trước khi xóa ảnh cũ.
7. Khi xóa ảnh, kiểm tra các bản ghi đang tham chiếu ảnh đó.
8. Không xóa ảnh Cloudinary nếu ảnh vẫn đang được sử dụng ở nơi khác.
   Không tự ý thay đổi cấu trúc bảng hình ảnh hoặc quan hệ khóa ngoại khi
   chưa kiểm tra database.
   5.8. Response và xử lý lỗi
   Global ResponseInterceptor chuẩn hóa response thành công thông qua
   ResponseSuccessInterceptor.

Ví dụ cấu trúc:
{
"status": "success",
"statusCode": 200,
"data": {
"message": "Thành công"
}
}
Quy tắc:

- Service trả về dữ liệu cần thiết.
- Không tự bọc response thêm một lần nếu Interceptor đã xử lý.
- Giữ tương thích với cấu trúc response hiện tại của Frontend.
- Chỉ sử dụng @RawResponse() khi thực sự cần bỏ qua Interceptor.
  Sử dụng Exception phù hợp:

  Exception Trường hợp
  BadRequestException Dữ liệu không hợp lệ
  NotFoundException Không tìm thấy dữ liệu
  UnauthorizedException Chưa đăng nhập hoặc JWT không hợp lệ
  ForbiddenException Không đủ quyền
  InternalServerErrorException Lỗi hệ thống hoặc dịch vụ bên ngoài

Thông báo lỗi phải viết bằng tiếng Việt có dấu, rõ ràng và dễ hiểu.
5.9. Cấu hình và bảo mật Backend

- Không hardcode thông tin kết nối database, Cloudinary hoặc JWT
  Secret.
- Không hardcode Database URL, JWT Secret hoặc Cloudinary Secret.
- Không bỏ qua kiểm tra JWT, Role và quyền sở hữu dữ liệu.
- Không thực hiện SQL phá hủy dữ liệu khi chưa được xác nhận.

6. Quy tắc Mobile
   6.1. Models

- Kiểm tra Models hiện có trước khi tạo hoặc chỉnh sửa.
- Tái sử dụng Model nếu đúng mục đích và cấu trúc dữ liệu.
- Model phải phù hợp với dữ liệu thực tế.
- Xử lý null safety đúng yêu cầu.
- Phân biệt Request Model và Response Model khi cần thiết.
- Không tạo Model dư thừa hoặc trùng lặp.
- Không tự ý thêm field hoặc thay đổi cấu trúc dữ liệu.
- Không dùng chung Model nếu cấu trúc hoặc ý nghĩa nghiệp vụ không
  tương thích.
- Kiểm tra các nơi sử dụng Model trước khi chỉnh sửa.
  6.2. Services
- Services chịu trách nhiệm xử lý nghiệp vụ và giao tiếp với API.
- Sử dụng package http theo kiến trúc hiện tại.
- Không đặt logic UI trong Services.
- Xử lý Response, Status Code và Error phù hợp.
- Tái sử dụng Services và phương thức hiện có khi phù hợp.
- Không tự ý tạo Repository hoặc tầng xử lý trung gian mới.
- Không gộp các nghiệp vụ độc lập chỉ để giảm số lượng Service.
- Không tạo phương thức Service trùng chức năng.
- Không tự ý thay đổi hành vi của phương thức đang được sử dụng ở chức
  năng khác.
  6.3. Provider và State Management
- Sử dụng Provider theo kiến trúc hiện tại.
- Quản lý state tại đúng thành phần chịu trách nhiệm.
- Tránh đưa state nghiệp vụ phức tạp vào Widget.
- Cập nhật state nhất quán và sử dụng notifyListeners() khi cần.
- Xử lý loading, success và error phù hợp.
- Tránh request trùng lặp hoặc không cần thiết.
- Không tạo biến state trùng chức năng.
- Không để Provider phụ thuộc trực tiếp vào UI.
- Không gộp các state có nghiệp vụ độc lập nếu không phù hợp.
- Tái sử dụng Provider hiện có khi đúng trách nhiệm.
  6.4. UI và Widgets
- Tuân thủ UI Design và cách tổ chức Widget hiện tại.
- Ưu tiên tái sử dụng Widget và component.
- Không tự ý thay đổi giao diện ngoài phạm vi yêu cầu.
- Không đưa API calls hoặc business logic vào UI.
- Đảm bảo xử lý loading, error và tương tác người dùng phù hợp.
- Giữ code Widget rõ ràng, dễ đọc và dễ bảo trì.
- Không tự ý thay đổi design system hoặc style convention hiện tại.
- Không tạo Widget trùng chức năng.
- Không tự ý thay đổi luồng điều hướng hoặc tương tác hiện có.
  6.5. Local Storage và bảo mật
- Tái sử dụng tiện ích lưu trữ hiện có trong utils/.
- Sử dụng FlutterSecureStorage cho dữ liệu cần bảo mật.
- Không tự ý tạo thêm cơ chế lưu trữ mới.
- Không hardcode thông tin nhạy cảm.
- Không ghi password, token hoặc dữ liệu nhạy cảm vào log.
- Không tự ý thay đổi cơ chế Authentication hoặc Authorization.
- Không xem Client-side validation là cơ chế bảo mật thay thế Backend.
- Không tự ý thay đổi cách lưu trữ hoặc vòng đời token.
  6.6. Navigation
- Sử dụng GoRouter hiện có.
- Không tự ý tạo Router mới hoặc thay đổi cấu trúc Routing.
- Tái sử dụng route và redirect hiện có khi phù hợp.
- Không để business logic điều hướng phân tán trong nhiều Widget.
- Kiểm tra ảnh hưởng của thay đổi Navigation đến các chức năng khác.
- Tránh redirect loop hoặc điều hướng không đúng trạng thái ứng dụng.
- Không tự ý thay đổi route của chức năng khác.

7. Quy tắc tích hợp Backend và Mobile
   Đây là quy tắc bắt buộc đối với mọi task xuyên suốt hai phần.
   7.1. Kiểm tra và khám phá API (API Discovery)
   Trước khi sử dụng hoặc triển khai API:
1. Xác định vị trí source code Backend trong workspace.
1. Kiểm tra cấu trúc Backend.
1. Tìm Controller, Route, Service và DTO liên quan.
1. Kiểm tra Database Schema, Model và quan hệ dữ liệu nếu cần.
1. Đọc logic xử lý thực tế của API liên quan.
1. Kiểm tra Authentication, Authorization, Validation và Error
   Handling.
1. Xác định API hiện có có đáp ứng đúng nghiệp vụ được yêu cầu hay
   không.
   Không được chỉ dựa vào tên file, Controller, Service, Endpoint, Model
   hoặc suy đoán từ code Frontend. Phải kiểm tra logic xử lý thực tế.

Khi tìm API liên quan, phải xác định:

- Endpoint và HTTP Method.
- Controller/Route xử lý.
- Service xử lý nghiệp vụ.
- Request Parameters/Body.
- Response Structure.
- Validation.
- Authentication/Authorization.
- Quan hệ với các chức năng khác.
  Phân loại API sau khi kiểm tra:

1. API phù hợp: Đã tồn tại và đáp ứng đầy đủ nghiệp vụ.
2. API phù hợp một phần: Đã tồn tại nhưng chưa đáp ứng toàn bộ yêu
   cầu.
3. API không phù hợp: Có tên hoặc chức năng tương tự nhưng nghiệp
   vụ khác.
4. API chưa tồn tại: Chưa tìm thấy API đáp ứng yêu cầu.
   Không dùng API nhóm 3 để thay thế API được yêu cầu. Không kết luận API
   chưa tồn tại khi chưa kiểm tra các thành phần liên quan trong Backend.
   7.2. Tính độc lập của nghiệp vụ và API

- Mỗi API phải có trách nhiệm nghiệp vụ rõ ràng.
- Không tự ý gộp các nghiệp vụ độc lập vào cùng một API.
- Không tự ý dùng API của chức năng khác để thay thế API mới.
- Không tự ý thay đổi mục đích hoặc thêm logic nghiệp vụ mới vào API
  hiện có.
- Không tự ý sửa Request hoặc Response của API hiện tại.
- Không tạo API mới trùng hoàn toàn chức năng với API đã tồn tại.
- Không giả định hai API có cùng dữ liệu đầu vào thì có cùng nghiệp
  vụ.
- Không giả định hai API trả về dữ liệu tương tự thì có thể thay thế
  cho nhau.
- Có thể dùng chung Service, Model hoặc tiện ích kỹ thuật nếu thực sự
  phù hợp và không làm thay đổi nghiệp vụ của chức năng khác.
- API độc lập về nghiệp vụ không bắt buộc phải có Service hoặc Model
  hoàn toàn riêng biệt.
  7.3. Đối chiếu Contract giữa Backend và Mobile
  Khi triển khai chức năng Flutter sử dụng Backend, phải xác minh:
- Request Model khớp với dữ liệu Backend thực tế.
- Response Model khớp với Response thực tế.
- HTTP Method chính xác.
- Endpoint chính xác.
- Query Parameters và Request Body đúng.
- Kiểu dữ liệu và trường null được xử lý đúng.
- Không tự ý thêm hoặc bỏ field.
- Không tự tạo response structure theo suy đoán.
- Không tự ý thay đổi Backend chỉ để phù hợp với Model Flutter.
- Nếu Frontend và Backend không đồng nhất, phải báo cáo điểm không
  khớp trước khi chỉnh sửa.
  Không được tự ý tạo dữ liệu giả hoặc API giả để thay thế dữ liệu Backend
  thực tế nếu chưa được cho phép.
  7.4. Khi chưa xác định được API hoặc Contract
  Phải dừng trước khi triển khai nếu:
- Không tìm thấy API phù hợp.
- Có nhiều API có khả năng đáp ứng nhưng nghiệp vụ chưa rõ.
- API hiện có chỉ đáp ứng một phần.
- Không xác định được API mới có cần độc lập hay không.
- Có nguy cơ ảnh hưởng đến API khác.
- Không xác định được Request/Response.
- Backend không có trong workspace hoặc không thể truy cập.
  Khi đó, báo cáo vấn đề, nêu giới hạn, đưa ra phương án và chờ người dùng
  xác nhận.

8. Quy trình thực hiện task bắt buộc
   Mọi task phải tuân thủ 6 bước sau. Không bỏ qua bước kiểm tra chỉ vì cho
   rằng task đơn giản.
   Bước 1 --- Analyze

- Đọc CLAUDE.md và quy định liên quan.
- Kiểm tra cấu trúc workspace.
- Xác định task thuộc Backend, Mobile hay cả hai.
- Xác định module và file liên quan.
- Đọc code thực tế và logic đang hoạt động.
- Kiểm tra khả năng tái sử dụng.
- Nếu task liên quan API, phải kiểm tra Backend và đối chiếu API hiện
  có.
- Nếu task liên quan database, kiểm tra schema và cấu trúc MySQL thực
  tế.
- Xác định các thành phần có nguy cơ bị ảnh hưởng.
  Bước 2 --- Propose
  Phải báo cáo trước khi code.

A. Phân tích hiện trạng

- Cấu trúc hiện tại.
- Các file liên quan.
- Logic đang hoạt động.
- Thành phần có thể tái sử dụng.
  B. Phân tích API và Backend (nếu có)
- Danh sách API đã tìm thấy.
- Endpoint và HTTP Method.
- Nghiệp vụ thực tế của từng API liên quan.
- Request và Response.
- API nào phù hợp, API nào không phù hợp và lý do.
- Có cần API mới hay không.
- Có cần chỉnh sửa Backend hay không.
- Bảng và quan hệ database liên quan.
  C. Phương án triển khai
- Logic sẽ triển khai.
- Thành phần sẽ sử dụng.
- Cách kết nối Provider, Service, Model và API.
- Cách xử lý loading, success và error.
- Các thay đổi cần thiết ở Backend và/hoặc Mobile.
  D. Danh sách file
- File dự kiến chỉnh sửa.
- File dự kiến tạo mới.
- File dự kiến xóa (nếu có).
- Lý do thay đổi từng file.
  E. Rủi ro và ảnh hưởng
- Chức năng có thể bị ảnh hưởng.
- Nguy cơ trùng API.
- Nguy cơ gộp sai nghiệp vụ.
- Nguy cơ ảnh hưởng dữ liệu.
- Khả năng phát sinh regression.
  Bước 3 --- Wait for Approval
- Chờ người dùng xác nhận kế hoạch.
- Không tự ý code hoặc thay đổi database trước khi được duyệt.
- Không tự mở rộng phạm vi đã được duyệt.
- Chỉ thực hiện đúng nội dung được chấp thuận.
- Nếu phát hiện cần thay đổi kế hoạch, phải báo cáo và chờ xác nhận
  lại.
  Bước 4 --- Implement
- Triển khai theo kế hoạch đã duyệt.
- Chỉ sửa các file đã được thống nhất.
- Giữ nguyên kiến trúc và coding convention hiện tại.
- Tái sử dụng code hiện có khi phù hợp.
- Không refactor lan man.
- Không tạo file, dependency hoặc thay đổi ngoài phạm vi cho phép.
- Không chỉnh sửa Backend nếu task chưa cho phép.
- Không thay đổi nghiệp vụ của API khác.
- Giữ phạm vi diff nhỏ và tập trung.
  Bước 5 --- Verify
  Backend:
  npx tsc --noEmit
  Đồng thời kiểm tra:
- Lỗi TypeScript.
- Import và dependency.
- API và quyền truy cập.
- Dữ liệu trả về.
- Trường hợp lỗi và dữ liệu biên.
- Tính đúng đắn của truy vấn và điều kiện Soft Delete.
  Mobile:
  flutter analyze
  Đồng thời kiểm tra:
- Compile và lỗi liên quan.
- Các luồng bị ảnh hưởng.
- Request/Response với Backend thực tế nếu có thể.
- API mới không làm thay đổi nghiệp vụ API khác.
- Không phát sinh regression.
- Các file thay đổi đúng với kế hoạch đã duyệt.
  Chỉ chạy lệnh phù hợp với cấu hình thực tế. Nếu không thể kiểm tra, phải
  ghi rõ lý do. Không được tuyên bố kiểm tra thành công khi chưa thực
  hiện. Không tự sửa thêm vấn đề ngoài phạm vi task.
  Bước 6 --- Report
  Báo cáo kết quả thực tế bằng tiếng Việt, gồm:
- Những gì đã kiểm tra.
- Các file đã tạo, chỉnh sửa hoặc xóa.
- Nội dung/chức năng đã triển khai.
- API đã sử dụng, thêm mới hoặc thay đổi.
- Database có thay đổi hay không; bảng/cột/quan hệ bị ảnh hưởng nếu
  có.
- Xác nhận phạm vi nghiệp vụ.
- Kết quả kiểm tra thực tế.
- Lỗi còn tồn tại.
- Phần chưa hoàn thành và vấn đề cần người dùng xử lý hoặc xác nhận.
- Hướng dẫn kiểm thử phù hợp nếu cần.
  Không tuyên bố hoàn thành hoặc kiểm tra thành công nếu chưa xác minh.

9. Git và Change Control

- Không tự ý commit hoặc push.
- Không thay đổi Git configuration.
- Không tự ý revert thay đổi của người dùng.
- Không ghi đè code chưa được kiểm tra.
- Giữ phạm vi diff nhỏ và tập trung.
- Cung cấp danh sách file thay đổi để người dùng review.
- Không xóa hoặc ghi đè những thay đổi chưa được commit của người
  dùng.

10. Bảo mật và các hành vi nghiêm cấm
    Claude Code không được:

- Tự suy đoán nghiệp vụ, API, dữ liệu hoặc yêu cầu.
- Tự mở rộng phạm vi task.
- Tự ý refactor ngoài phạm vi.
- Tự ý thay đổi kiến trúc hoặc cấu trúc thư mục.
- Tự ý tạo, xóa, di chuyển hoặc đổi tên file/folder.
- Tự ý tạo file/class/Widget/Service/Model trùng chức năng.
- Tự ý tạo dependency hoặc cài package.
- Tự ý triển khai trước khi kế hoạch được xác nhận.
- Tự ý thay đổi nghiệp vụ đang hoạt động.
- Tự ý thay đổi API, Endpoint, HTTP Method, Request hoặc Response.
- Sử dụng API khác nghiệp vụ chỉ vì cấu trúc tương tự.
- Gộp các API có nghiệp vụ độc lập.
- Tự tạo dữ liệu giả để thay thế dữ liệu Backend thực tế.
- Tự ý thay đổi Backend chỉ để phù hợp với Model Flutter.
- Tự ý thay đổi cơ chế Authentication, Authorization hoặc vòng đời
  token.
- Hardcode Database URL, JWT Secret, Cloudinary Secret hoặc thông tin
  nhạy cảm.
- Ghi password, token hoặc dữ liệu nhạy cảm vào log.
- Bỏ qua kiểm tra JWT, Role, quyền sở hữu dữ liệu hoặc Soft Delete.
- Truy vấn Prisma trực tiếp trong Controller.
- Tự ý xóa cứng dữ liệu nghiệp vụ.
- Chạy DROP TABLE, TRUNCATE, DELETE hoặc SQL phá hủy dữ liệu khi
  chưa được xác nhận.
- Sử dụng Prisma Migration hoặc tạo/quản lý prisma/migrations/.
- Chạy prisma migrate dev, migrate deploy, migrate reset hoặc
  migrate resolve.
- Tự ý commit, push hoặc thay đổi Git configuration.
- Báo cáo đã kiểm tra hoặc hoàn thành khi chưa thực hiện.

11. Thứ tự ưu tiên khi có xung đột
    Khi có xung đột giữa yêu cầu hoặc quy định, áp dụng thứ tự:
1. Yêu cầu trực tiếp của người dùng trong task hiện tại.
1. Quy định trong CLAUDE.md và các quy định bổ sung áp dụng cho phạm
   vi liên quan.
1. Kiến trúc và coding convention hiện có.
1. Tính chính xác của dữ liệu và Backend API.
1. Tính độc lập của các nghiệp vụ.
1. Tính ổn định, bảo mật và khả năng bảo trì.
1. Các đề xuất cải tiến khác.
   Nếu yêu cầu trực tiếp có khả năng gây mất dữ liệu, lộ thông tin nhạy cảm
   hoặc xung đột với cấu trúc thực tế, phải nêu rõ rủi ro và xin xác nhận
   trước khi thực hiện.
1. Thông tin cần có trong từng task
   CLAUDE.md chỉ quy định cách làm việc, kiến trúc và quy trình; không tự
   định nghĩa nghiệp vụ từng chức năng.

Mỗi task nên cung cấp riêng:

- Mục tiêu.
- Nghiệp vụ cần triển khai.
- Phạm vi Backend/Mobile.
- Tiêu chí hoàn thành.
- Quyền chỉnh sửa Backend, Mobile và Database nếu có yêu cầu đặc biệt.
  Nguyên tắc quan trọng nhất: Đọc code trước khi sửa. Kiểm tra Backend
  trước khi sử dụng API. Kiểm tra MySQL trước khi thay đổi schema. Xác
  minh nghiệp vụ trước khi tái sử dụng. Giữ độc lập giữa các chức năng. Đề
  xuất trước khi code và chỉ triển khai sau khi được xác nhận.
