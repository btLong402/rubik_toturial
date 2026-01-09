# **BÁO CÁO NGHIÊN CỨU KỸ THUẬT CHUYÊN SÂU: KIẾN TRÚC TỐI ƯU HÓA HIỆU NĂNG VÀ TRẢI NGHIỆM NGƯỜI DÙNG CHO HỆ THỐNG RUBIK THÔNG MINH (SMART CUBE)**

## **1\. TỔNG QUAN ĐIỀU HÀNH VÀ BỐI CẢNH NGHIÊN CỨU**

### **1.1. Sự Hội Tụ Của Các Hệ Thống "Phygital" và Thách Thức Thời Gian Thực**

Trong thập kỷ qua, ngành công nghiệp thiết bị giải trí đã chứng kiến sự chuyển dịch mô hình mạnh mẽ từ các vật thể vật lý tĩnh tại sang các hệ sinh thái "Phygital" (Physical \+ Digital) – nơi sự tương tác vật lý được số hóa và phản hồi trong thời gian thực. Khối lập phương Rubik, biểu tượng trí tuệ cổ điển với hơn 43 tỷ tỷ ($4.3 \\times 10^{19}$) trạng thái hoán vị, đã trở thành tiền đồn cho cuộc cách mạng này.1 Sự ra đời của Smart Cube (Khối Rubik thông minh) tích hợp cảm biến quán tính (IMU) và vi điều khiển đã mở ra khả năng theo dõi từng nước đi của người chơi, phân tích hiệu suất và hướng dẫn giải tự động.2

Tuy nhiên, việc xây dựng một ứng dụng di động có khả năng đồng bộ hóa trạng thái vật lý của khối Rubik với mô hình 3D ảo trên màn hình, trong khi vẫn duy trì thuật toán tìm kiếm lời giải phức tạp, đặt ra những thách thức kỹ thuật đa chiều. Yêu cầu tối thượng của người dùng hiện đại là độ mượt mà tuyệt đối, được định lượng bằng chỉ số 60 FPS (khung hình/giây) cho hiển thị và độ trễ dưới 100ms (mili-giây) cho phản hồi tương tác.3 Bất kỳ sự sụt giảm nào về tốc độ khung hình (frame drop) hay sự trễ nải trong kết nối (latency) đều phá vỡ ảo giác về sự kết nối trực tiếp, dẫn đến sự suy giảm nghiêm trọng về trải nghiệm người dùng (UX) và sự tin cậy vào hệ thống.5

Báo cáo này tập trung phân tích sâu các rào cản kỹ thuật và đề xuất giải pháp kiến trúc toàn diện cho hai vấn đề cốt lõi: (1) **Chiến lược Loading và Khởi tạo** cho các thuật toán tính toán nặng như min2phase để loại bỏ hiện tượng treo ứng dụng (ANR); và (2) **Chiến lược Đồng bộ hóa và Nội suy Chuyển động**, sử dụng toán học Quaternion và bộ lọc Kalman để biến các luồng dữ liệu rời rạc từ cảm biến thành chuyển động 3D mượt mà.2

### **1.2. Phạm Vi và Phương Pháp Tiếp Cận Kiến Trúc**

Để giải quyết bài toán hiệu năng trên các thiết bị di động có tài nguyên hạn chế, báo cáo áp dụng phương pháp tiếp cận **Kiến Trúc Tính Toán Lai (Hybrid Compute Architecture)**. Thay vì phụ thuộc hoàn toàn vào ngôn ngữ bậc cao (Dart/Flutter) vốn bị giới hạn bởi cơ chế thu gom rác (Garbage Collection \- GC), hệ thống đề xuất việc ủy quyền các tác vụ tính toán chuyên sâu xuống tầng Native (C++) thông qua giao diện FFI (Foreign Function Interface).4

Phạm vi phân tích bao gồm:

* **Tầng Vật Lý & Giao Thức (Physical & Protocol Layer):** Phân tích sâu các đặc tả gói tin Bluetooth Low Energy (BLE), cơ chế bảo mật AES-128 của dòng GAN Cube, và chiến lược đàm phán MTU để tối ưu hóa băng thông.2  
* **Tầng Thuật Toán (Algorithmic Layer):** Tối ưu hóa thuật toán Kociemba (min2phase) thông qua kỹ thuật tuần tự hóa bộ nhớ (Serialization) và mô hình đa luồng thường trực (Persistent Isolates).4  
* **Tầng Hiển Thị & Tương Tác (Rendering & UX Layer):** Ứng dụng toán học Quaternion (SLERP) và các kỹ thuật che giấu độ trễ (Latency Masking) để tạo ra trải nghiệm người dùng liền mạch.1

## ---

**2\. PHÂN TÍCH HIỆU NĂNG CỐT LÕI VÀ CHIẾN LƯỢC KHỞI TẠO (LOADING STRATEGY)**

Trái tim của một ứng dụng giải Rubik thông minh là khả năng tìm ra lời giải tối ưu cho bất kỳ trạng thái nào trong số $4.3 \\times 10^{19}$ trạng thái khả dĩ. Thuật toán min2phase (dựa trên thuật toán Hai Giai Đoạn của Herbert Kociemba) hiện là giải pháp tối ưu nhất, cân bằng giữa tốc độ tìm kiếm và yêu cầu bộ nhớ.8 Tuy nhiên, bản chất của thuật toán này tạo ra một "điểm nghẽn" (bottleneck) nghiêm trọng tại thời điểm khởi tạo, ảnh hưởng trực tiếp đến UX.

### **2.1. Bản Chất Toán Học và Gánh Nặng Khởi Tạo Của Min2Phase**

Thuật toán Kociemba hoạt động bằng cách chia bài toán giải Rubik thành hai giai đoạn (Phase 1 và Phase 2\) và sử dụng các bảng tra cứu khổng lồ (Pruning Tables) để ước lượng khoảng cách từ trạng thái hiện tại đến đích.

* **Cơ chế Pruning Tables:** Đây là các bảng dữ liệu được tính toán trước, lưu trữ số bước tối thiểu cần thiết để giải quyết một nhóm các phần tử (ví dụ: định hướng góc, hoán vị cạnh). Để tiết kiệm bộ nhớ, min2phase sử dụng tính đối xứng (symmetry reduction) để nén không gian trạng thái.4  
* **Chi phí Khởi tạo:** Khi ứng dụng khởi động, thuật toán phải giải nén và tái cấu trúc các bảng này trong bộ nhớ RAM. Quá trình này bao gồm hàng triệu phép toán bitwise và truy xuất bộ nhớ ngẫu nhiên. Trên các thiết bị di động cao cấp, việc này có thể chỉ mất 200ms, nhưng trên các thiết bị tầm trung hoặc giá rẻ (low-end devices), thời gian khởi tạo có thể kéo dài từ **500ms đến hơn 2000ms** (2 giây).4

Nếu quá trình khởi tạo này (min2phase.init()) được gọi trực tiếp trên Luồng Chính (Main Thread/UI Thread), hệ quả tất yếu là giao diện ứng dụng sẽ bị "đóng băng" hoàn toàn. Trong nguyên tắc UX cơ bản, bất kỳ phản hồi nào chậm trễ hơn 100ms đều khiến người dùng cảm thấy mất kết nối; trễ hơn 1 giây sẽ phá vỡ dòng suy nghĩ (flow of thought).3 Một ứng dụng bị treo 2 giây ngay khi mở là điều không thể chấp nhận được đối với tiêu chuẩn thương mại.

### **2.2. Kiến Trúc Persistent Isolate (Luồng Cách Ly Thường Trực)**

Để giải quyết vấn đề chặn UI (UI Blocking), giải pháp thông thường là sử dụng lập trình bất đồng bộ (Future, async/await). Tuy nhiên, trong Dart, Future vẫn chạy trên cùng một luồng sự kiện (Event Loop) với UI. Do đó, các tác vụ tính toán nặng vẫn sẽ gây giật lag (Jank). Giải pháp bắt buộc là sử dụng **Isolates** – các luồng xử lý thực sự với vùng nhớ riêng biệt.11

Tuy nhiên, việc tạo mới một Isolate (Isolate.spawn hoặc compute()) cũng có chi phí khởi tạo riêng (khoảng 50-100ms). Nếu ứng dụng tạo và hủy Isolate liên tục cho mỗi lần giải toán, tổng độ trễ sẽ tăng lên. Báo cáo đề xuất kiến trúc **Persistent Isolate** (Isolate Thường Trực).4

#### **2.2.1. Cơ Chế Hoạt Động Của Persistent Isolate**

Kiến trúc này thiết lập một "Solver Worker" chạy ngầm song song với vòng đời của ứng dụng:

1. **Giai đoạn Bootstrap (Khởi động):** Ngay khi ứng dụng được mở (tại hàm main()), Main Isolate sẽ ra lệnh sinh ra Solver Isolate.  
2. **Khởi tạo Nền (Background Initialization):** Solver Isolate lập tức gọi vào tầng C++ (thông qua FFI) để thực thi init\_solver(). Quá trình tính toán bảng Pruning diễn ra hoàn toàn trong Isolate này, tiêu tốn CPU nhưng không hề ảnh hưởng đến khả năng phản hồi của UI Thread.4  
3. **Kênh Giao Tiếp (Communication Channel):** Hai luồng thiết lập một kênh giao tiếp hai chiều (SendPort và ReceivePort). Main Isolate gửi trạng thái khối (chuỗi Facelets) và Solver Isolate trả về chuỗi lời giải.  
4. **Trạng thái Sẵn sàng (Ready State):** Khi Solver Isolate hoàn tất việc nạp bảng, nó gửi một tín hiệu READY về Main Isolate. Giao diện người dùng lúc này mới kích hoạt các nút chức năng "Giải" hoặc "Gợi ý", chuyển từ trạng thái Loading sang trạng thái Tương tác.1

### **2.3. Kỹ Thuật Tuần Tự Hóa (Serialization) và Caching Bộ Nhớ**

Mặc dù Persistent Isolate giúp UI không bị treo, nhưng người dùng vẫn phải chờ đợi 2 giây để thuật toán sẵn sàng. Để loại bỏ hoàn toàn thời gian chờ này trong các lần sử dụng sau, báo cáo đề xuất kỹ thuật **Serialization & Caching**.4

#### **2.3.1. Quy Trình Lưu Trữ Bảng Pruning**

Thay vì tính toán lại các bảng Pruning mỗi lần khởi động, hệ thống sẽ thực hiện quy trình sau:

* **Lần chạy đầu tiên (Cold Start):**  
  * Hệ thống tính toán bảng Pruning trong RAM.  
  * Sau khi hoàn tất, hệ thống thực hiện tuần tự hóa (Serialize) toàn bộ cấu trúc dữ liệu này thành một chuỗi nhị phân (Binary Blob).  
  * Dữ liệu được ghi xuống bộ nhớ đệm (Cache Directory) của thiết bị dưới dạng file (ví dụ: min2phase\_tables.bin).  
* **Các lần chạy tiếp theo (Warm Start):**  
  * Solver Isolate kiểm tra sự tồn tại của file cache.  
  * Nếu tồn tại, hệ thống sử dụng hàm fread (C++) để đọc trực tiếp dữ liệu từ đĩa vào RAM. Tốc độ đọc file tuần tự nhanh hơn gấp nhiều lần so với việc tính toán lại từ đầu (chỉ tốn khoảng **20-50ms** so với 2000ms).4  
  * Nếu file bị lỗi hoặc phiên bản thuật toán thay đổi, hệ thống tự động quay lại quy trình tính toán gốc (Fallback Mechanism).

**Bảng 1: So sánh Hiệu năng Khởi tạo giữa các Chiến lược**

| Chiến Lược | Thời Gian (Low-End Device) | Tác Động Lên UI | Trải Nghiệm Người Dùng |
| :---- | :---- | :---- | :---- |
| Chạy trên Main Thread | \~2000 ms | **Treo cứng (Freeze)** | Rất Tệ (Có thể bị ANR) |
| Isolate (Tính toán lại) | \~2000 ms | Mượt mà (nhưng nút bị vô hiệu) | Chấp nhận được |
| **Isolate \+ Caching** | **\< 50 ms** | **Tức thì** | **Xuất Sắc** |

### **2.4. Thiết Kế UX Cho Trạng Thái Chờ (Loading UX Strategy)**

Ngay cả với các tối ưu kỹ thuật, vẫn sẽ có những tình huống (như lần đầu cài đặt) mà người dùng phải chờ đợi. Lúc này, gánh nặng được chuyển sang thiết kế UX để quản lý "Thời gian cảm nhận" (Perceived Time).5

#### **2.4.1. Nguyên Tắc "Progressive Disclosure" (Tiết Lộ Dần Dần)**

Thay vì sử dụng một vòng xoay vô hồn (Spinner) khiến người dùng cảm thấy thời gian trôi qua chậm chạp, hệ thống áp dụng chiến lược hiển thị thông tin tiến trình.1

* **Skeleton Screens (Màn hình khung xương):** Trong khi dữ liệu đang được nạp, giao diện hiển thị khung sườn màu xám của ứng dụng (placeholder). Điều này đánh lừa não bộ rằng cấu trúc ứng dụng đã sẵn sàng, chỉ đang tải chi tiết nội dung, tạo cảm giác tốc độ nhanh hơn thực tế.5  
* **Dynamic Micro-copy (Văn bản trạng thái động):** Hệ thống cập nhật thông báo trạng thái mỗi 500ms để giữ sự chú ý của người dùng. Chuỗi thông báo được thiết kế để mang tính kỹ thuật nhưng dễ hiểu:  
  1. "Đang khởi động engine tính toán..."  
  2. "Đang tối ưu hóa bộ nhớ..."  
  3. "Đang nạp dữ liệu bảng..."  
  4. "Sẵn sàng\!"  
     Việc thay đổi văn bản liên tục tạo cảm giác hệ thống đang làm việc tích cực.1

#### **2.4.2. Quản Lý Ngưỡng Thời Gian (Timing Thresholds)**

Dựa trên các nghiên cứu về tâm lý học hành vi người dùng 14, hệ thống áp dụng các phản hồi khác nhau tùy thuộc vào thời gian chờ dự kiến:

* **Dưới 200ms:** Không hiển thị bất kỳ hiệu ứng loading nào. Việc hiển thị spinner trong thời gian quá ngắn (flicker) gây xao nhãng không cần thiết.  
* **200ms \- 5 giây:** Sử dụng Skeleton Screen hoặc Loading Indicator nhỏ gọn.  
* **Trên 5 giây (Sự cố):** Nếu quá trình khởi tạo kéo dài quá lâu (ví dụ do thiết bị quá yếu), hệ thống cần hiển thị thông báo trấn an: *"Việc tối ưu hóa lần đầu có thể mất vài giây..."* và cung cấp một thanh tiến trình (Progress Bar) cụ thể nếu có thể.1

## ---

**3\. CHIẾN LƯỢC KẾT NỐI IOT VÀ XỬ LÝ ĐỘ TRỄ MẠNG**

Sau khi giải quyết bài toán thuật toán, thách thức tiếp theo là đảm bảo sự đồng bộ giữa thế giới thực và ảo. Trong mô hình IoT (Internet of Things), Smart Cube đóng vai trò là thiết bị ngoại vi gửi dữ liệu trạng thái liên tục qua giao thức Bluetooth Low Energy (BLE). Độ trễ mạng (Network Latency) và mất gói tin (Packet Loss) là những kẻ thù lớn nhất của trải nghiệm 60 FPS.2

### **3.1. Phân Tích Giao Thức BLE và Điểm Nghẽn MTU**

Bluetooth Low Energy được thiết kế cho việc tiết kiệm năng lượng, không phải cho băng thông cao. Theo tiêu chuẩn BLE 4.0, đơn vị truyền tải tối đa (MTU \- Maximum Transmission Unit) mặc định chỉ là **23 bytes**. Sau khi trừ đi 3 bytes cho Header của giao thức ATT, chỉ còn lại **20 bytes** cho dữ liệu tải trọng (Payload).2

#### **3.1.1. Vấn Đề Phân Mảnh (Fragmentation)**

Các Smart Cube hiện đại như GAN 356i hay GAN 12ui sử dụng mã hóa AES-128 để bảo mật dữ liệu. Một gói tin trạng thái đầy đủ bao gồm: Quaternion (8 bytes), Trạng thái các mặt (Face State \- 6-9 bytes), Gyroscope (6 bytes), Timestamp và Checksum. Tổng kích thước gói tin thường vượt quá 20 bytes.2  
Nếu hệ thống sử dụng MTU mặc định, gói tin này sẽ bị phần cứng Bluetooth chia nhỏ (phân mảnh) thành nhiều gói tin con.

* **Hậu quả:** Ứng dụng phải chờ nhận đủ tất cả các mảnh rồi mới có thể ghép lại và giải mã. Điều này làm tăng độ trễ lên gấp nhiều lần (do khoảng thời gian giữa các gói tin \- Connection Interval). Nghiêm trọng hơn, nếu một mảnh bị mất do nhiễu sóng, toàn bộ gói tin sẽ bị hỏng, dẫn đến việc mất đồng bộ trạng thái.2

#### **3.1.2. Chiến Lược Đàm Phán MTU (MTU Negotiation Strategy)**

Để khắc phục, hệ thống bắt buộc phải thực hiện quy trình đàm phán tăng kích thước MTU ngay sau khi kết nối. Tuy nhiên, quy trình này có sự khác biệt lớn giữa Android và iOS.2

* **Trên Android:** Hệ điều hành cho phép ứng dụng chủ động yêu cầu MTU. Driver của hệ thống sẽ gọi lệnh device.requestMtu(512). Mức 512 bytes là mức an toàn, đảm bảo bất kỳ gói tin trạng thái nào của Rubik cũng có thể được truyền trọn vẹn trong một lần gửi (Atomic Transfer), loại bỏ hoàn toàn độ trễ do phân mảnh.2  
* **Trên iOS:** Apple quản lý chặt chẽ ngăn xếp Bluetooth và không cho phép ứng dụng gửi lệnh request MTU trực tiếp. Thay vào đó, iOS sẽ tự động đàm phán với thiết bị ngoại vi dựa trên khả năng phần cứng. Chiến lược của Driver trên iOS là **"Lắng nghe và Thích nghi" (Listen & Adapt)**. Driver sẽ đăng ký lắng nghe luồng sự kiện device.mtu. Chỉ khi iOS xác nhận MTU đã được nâng cấp (thường là 185 bytes trên các iPhone đời mới), Driver mới gửi lệnh Enable Notification để bắt đầu nhận dữ liệu. Điều này tránh việc thiết bị gửi dữ liệu lớn vào một "đường ống hẹp" ngay khi chưa sẵn sàng.2

### **3.2. Cơ Chế Bảo Mật và Thách Thức Định Danh (GAN Cube)**

Dòng thiết bị GAN Cube sử dụng cơ chế bảo mật đóng, yêu cầu giải mã AES-128 mới đọc được dữ liệu. Khóa giải mã (Key) không cố định mà được sinh ra từ địa chỉ MAC của thiết bị kết hợp với một chuỗi Salt đặc thù.2

#### **3.2.1. Vấn Đề Ẩn MAC Address trên iOS**

iOS thực thi chính sách quyền riêng tư nghiêm ngặt, ẩn địa chỉ MAC thực của thiết bị BLE và thay thế bằng một UUID ngẫu nhiên. Điều này phá vỡ thuật toán sinh khóa (Key Derivation Function \- KDF) vốn dựa trên MAC thực.2

* **Giải pháp Kỹ thuật:** Báo cáo đề xuất hai phương án vượt rào cản này:  
  1. **Khai thác Manufacturer Data:** Trước khi kết nối, trong gói tin quảng cáo (Advertising Packet), GAN Cube thường nhúng địa chỉ MAC thực vào trường Manufacturer Data (Key 0xFF). Dù iOS ẩn thuộc tính remoteId, nó vẫn cho phép đọc nội dung thô của gói quảng cáo. Driver cần phân tích (parse) chuỗi hex này để trích xuất MAC.2  
  2. **Giao thức Bắt tay (Handshake Protocol):** Nếu phương pháp trên thất bại, Driver sẽ gửi một lệnh đặc biệt (Op-code không mã hóa) ngay sau khi kết nối. Thiết bị sẽ phản hồi bằng một gói tin chứa thông tin hệ thống, bao gồm số Serial và MAC thực. Dữ liệu này sau đó được nạp vào hàm KDF để sinh khóa AES.1

### **3.3. Xử Lý Jitter và Mất Gói Tin (Packet Loss & Jitter Buffer)**

Trong môi trường sóng 2.4GHz dày đặc, việc mất gói tin là không thể tránh khỏi. Hiện tượng "Jitter" (sự biến thiên độ trễ) làm cho chuyển động của khối Rubik trên màn hình bị giật cục, lúc nhanh lúc chậm.16

* **Bộ đệm Jitter (Jitter Buffer):** Hệ thống cài đặt một bộ đệm nhỏ (khoảng 2-3 gói tin). Thay vì render ngay lập tức gói tin vừa nhận được, hệ thống đưa nó vào hàng đợi và render với một độ trễ cố định nhỏ (ví dụ: 30-50ms). Điều này giúp làm mượt dòng dữ liệu, biến các khoảng thời gian đến không đều (variable arrival times) thành luồng hiển thị đều đặn.16  
* **Kiểm tra tính toàn vẹn (Checksum):** Với các giao thức như GoCube (không mã hóa nhưng có Checksum ở cuối gói), hệ thống thực hiện kiểm tra CRC. Các gói tin lỗi sẽ bị loại bỏ ngay lập tức. Thay vì cố gắng sửa lỗi gói tin hỏng, hệ thống sử dụng thuật toán **Nội suy (Interpolation)** hoặc **Ngoại suy (Extrapolation)** để lấp đầy khoảng trống dữ liệu.2

## ---

**4\. TOÁN HỌC CỦA CHUYỂN ĐỘNG: NỘI SUY VÀ BỘ LỌC TÍN HIỆU**

Để đạt được mục tiêu 60 FPS, hệ thống không thể chỉ dựa vào dữ liệu thô từ cảm biến (thường chỉ gửi ở tần số 30-50Hz). Cần có một lớp xử lý toán học trung gian để "biến hóa" các điểm dữ liệu rời rạc thành chuyển động liên tục.

### **4.1. Quaternion: Ngôn Ngữ Của Chuyển Động 3D**

Trong đồ họa máy tính truyền thống, góc Euler (Pitch, Yaw, Roll) thường được sử dụng vì tính trực quan. Tuy nhiên, đối với ứng dụng Rubik, góc Euler là một lựa chọn tồi do vấn đề **Gimbal Lock** (Khóa trục). Khi hai trong ba trục quay trùng nhau (ví dụ xoay Pitch 90 độ), hệ thống mất đi một bậc tự do, khiến khối Rubik bị "kẹt" hoặc xoay loạn xạ.6

Hệ thống bắt buộc sử dụng **Quaternion** (một vector 4 chiều: $q \= w \+ xi \+ yj \+ zk$) để biểu diễn hướng.

* **Ưu điểm:** Quaternion hoạt động trên mặt cầu siêu việt 4 chiều (Hypersphere), đảm bảo tính liên tục và mượt mà trong mọi hướng quay. Không có điểm kỳ dị (singularity) nào gây ra Gimbal Lock.  
* Chuẩn hóa (Normalization): Dữ liệu từ cảm biến IMU thường chứa nhiễu, dẫn đến vector Quaternion không còn là vector đơn vị (độ dài $\\ne 1$). Điều này sẽ làm biến dạng (skew/scale) mô hình 3D. Driver cần thực hiện chuẩn hóa trước khi render:

  $$|q| \= \\sqrt{w^2 \+ x^2 \+ y^2 \+ z^2}$$  
  $$q\_{norm} \= \\frac{q}{|q|}$$

  .2

### **4.2. Thuật Toán SLERP (Spherical Linear Interpolation)**

Màn hình thiết bị hiện đại có tần số quét 60Hz, 90Hz hoặc thậm chí 120Hz. Trong khi đó, dữ liệu Bluetooth có thể chỉ đến ở tần số 60Hz hoặc thấp hơn. Để hiển thị mượt mà trên màn hình 120Hz, hệ thống cần tạo ra các khung hình trung gian.

Sử dụng nội suy tuyến tính thông thường (LERP) cho Quaternion là sai lầm, vì nó sẽ nội suy theo đường dây cung (chord) cắt xuyên qua mặt cầu, làm thay đổi vận tốc góc (angular velocity) của chuyển động, tạo cảm giác chuyển động không tự nhiên.20  
Giải pháp là SLERP – nội suy tuyến tính trên bề mặt cầu. SLERP đảm bảo khối Rubik xoay theo cung tròn ngắn nhất (great arc) với vận tốc góc không đổi.6  
Công thức SLERP:  
Cho hai quaternion $q\_1$ (trạng thái cũ) và $q\_2$ (trạng thái mới), tại thời điểm $t$ ($0 \\le t \\le 1$):

$$q\_t \= \\frac{\\sin((1-t)\\Omega)}{\\sin(\\Omega)}q\_1 \+ \\frac{\\sin(t\\Omega)}{\\sin(\\Omega)}q\_2$$

Trong đó $\\Omega$ là góc giữa hai quaternion, tính bằng $\\cos(\\Omega) \= q\_1 \\cdot q\_2$.7

### **4.3. Bộ Lọc Kalman: Khử Nhiễu Tín Hiệu IMU**

Cảm biến IMU (Gia tốc kế & Con quay hồi chuyển) trên Smart Cube rất nhạy cảm. Ngay cả khi người dùng giữ yên khối Rubik, nhiễu điện tử hoặc rung động tay nhỏ cũng có thể làm mô hình 3D rung lắc (Jitter). Để khắc phục, hệ thống áp dụng **Bộ lọc Kalman (Kalman Filter)**.22

#### **4.3.1. Mô Hình Toán Học Kalman**

Bộ lọc Kalman hoạt động dựa trên quy trình lặp hai bước: **Dự đoán (Predict)** và **Cập nhật (Update)**.

* **Trạng thái ($x$):** Vector trạng thái bao gồm hướng hiện tại (Quaternion) và vận tốc góc.  
* Dự đoán: Dựa trên định luật vật lý, hệ thống dự đoán trạng thái tiếp theo. Ví dụ: Nếu khối Rubik đang xoay nhanh, nó sẽ tiếp tục xoay theo quán tính.

  $$x\_{k|k-1} \= F\_k x\_{k-1|k-1} \+ B\_k u\_k$$  
* **Cập nhật:** Khi có dữ liệu mới từ cảm biến ($z\_k$), bộ lọc so sánh nó với dự đoán.  
  * Nếu dữ liệu cảm biến thay đổi quá đột ngột (nhiễu gai), bộ lọc (dựa trên ma trận hiệp phương sai sai số $P$ và ma trận nhiễu đo đạc $R$) sẽ "ít tin tưởng" vào dữ liệu mới hơn và bám sát vào dự đoán, giúp làm mượt chuyển động.  
  * Ngược lại, nếu dữ liệu cảm biến thay đổi hợp lý, bộ lọc sẽ điều chỉnh trạng thái để phản ánh thực tế nhanh chóng.22

Việc tinh chỉnh ma trận nhiễu quá trình ($Q$) và nhiễu đo đạc ($R$) là chìa khóa. Đối với Smart Cube, $R$ được đặt cao hơn khi khối Rubik đứng yên (để lọc rung) và giảm xuống khi phát hiện chuyển động nhanh (để giảm độ trễ phản hồi).25

## ---

**5\. KIẾN TRÚC RENDERING VÀ TRẢI NGHIỆM NGƯỜI DÙNG (VISUAL UX)**

Sau khi dữ liệu đã được làm sạch và nội suy, bước cuối cùng là hiển thị nó lên màn hình. Sự lựa chọn công nghệ render quyết định mức tiêu thụ pin và độ mượt của ứng dụng.

### **5.1. So Sánh Công Nghệ Render: Flutter Cube vs. Native Widget**

Có hai hướng tiếp cận chính để hiển thị 3D trong Flutter: sử dụng Engine 3D chuyên dụng (như flutter\_cube dựa trên OpenGL) hoặc sử dụng các Widget Native 2D biến hình giả lập 3D.6

**Bảng 2: So sánh Kỹ thuật Render 3D**

| Tiêu Chí | flutter\_cube (OpenGL/Mesh) | Native Transform (Matrix4) | Kiến Nghị |
| :---- | :---- | :---- | :---- |
| **Độ Chân Thực** | Cao (Lighting, Shadow, Texture) | Trung bình (Flat, Pseudo-3D) | flutter\_cube cho Replay/Showcase |
| **Hiệu Năng** | Trung bình (Tốn GPU/Pin) | **Rất Cao** (Tối ưu bởi Skia) | **Matrix4** cho Tương tác thời gian thực |
| **Tương Tác Chạm** | Khó (Cần Raycasting toán học) | **Dễ** (GestureDetector có sẵn) | **Matrix4** cho Game Play |
| **Tùy Biến UI** | Khó vẽ UI lên mặt khối | Dễ (Mỗi mặt là một Widget) | **Matrix4** cho Hướng dẫn/Academy |

Dựa trên phân tích, báo cáo kiến nghị sử dụng phương pháp **Native Widget-Based (Pseudo-3D)** cho các màn hình tương tác chính.

#### **5.1.1. Kỹ Thuật Pseudo-3D với Matrix4**

Khối Rubik được xây dựng từ 27 widget con (Cubies). Mỗi widget là một Container 2D được biến đổi bằng Transform(transform: Matrix4...).

* **Z-Sorting (Sắp xếp chiều sâu):** Đây là thách thức lớn nhất của phương pháp này. Vì Flutter vẽ theo cơ chế Stack (cái sau đè lên cái trước), hệ thống phải tự tính toán tọa độ $Z$ của 27 khối con tại mỗi khung hình. Sau đó, danh sách các widget được sắp xếp lại (Sort) sao cho các khối ở xa (Z nhỏ) được vẽ trước, khối ở gần (Z lớn) vẽ sau. Điều này đảm bảo tính đúng đắn về không gian mà không cần Z-Buffer của OpenGL.6

### **5.2. Hiển Thị "Ghost Cube" và Mũi Tên Chỉ Dẫn (Overlay)**

Trong chế độ Học tập (Academy), việc chỉ hiển thị khối Rubik là chưa đủ. Người dùng cần biết đích đến của viên gạch.

* **Ghost Cube:** Hệ thống render một bản sao bán trong suốt (Opacity 0.3) của khối Rubik tại trạng thái đích (Target State). Nhờ sử dụng Quaternion, Ghost Cube có thể được nội suy vị trí để "bay" từ vị trí hiện tại đến vị trí đích, giúp người dùng hình dung đường đi.6  
* **Mũi Tên Bezier:** Để vẽ các mũi tên cong chỉ hướng xoay (U, R'), hệ thống sử dụng CustomPainter với các đường cong Bezier bậc hai. Các điểm điều khiển của đường cong được tính toán dựa trên tọa độ 3D của tâm mặt xoay, sau đó chiếu (project) xuống màn hình 2D. Kỹ thuật này giúp mũi tên "bám dính" vào bề mặt khối 3D một cách tự nhiên khi người dùng xoay góc nhìn.6

### **5.3. Chiến Lược UX Che Giấu Độ Trễ (Latency Masking UX)**

Dù hệ thống có nhanh đến đâu, vẫn sẽ có những rào cản vật lý. UX đóng vai trò là lớp đệm tâm lý.1

* **Phản hồi tức thì (Instant Feedback):** Ngay khi người dùng chạm vào màn hình hoặc xoay khối vật lý, hệ thống phải phản hồi (âm thanh click, rung Haptic, hoặc highlight màu) trong vòng \< 50ms, ngay cả khi mô hình 3D chưa kịp cập nhật vị trí mới. Điều này đánh lừa não bộ rằng hệ thống phản hồi tức thì.5  
* **Thất bại êm đẹp (Fail Gracefully):** Nếu kết nối Bluetooth bị ngắt hoặc gói tin bị mất quá nhiều (Jitter buffer cạn kiệt), thay vì giật cục, mô hình 3D sẽ chuyển sang chế độ "Extrapolation" (trôi nhẹ theo quán tính) rồi dừng lại, hoặc hiển thị icon "Reconnecting" nhỏ ở góc, thay vì hiện popup lỗi chặn màn hình.1

## ---

**6\. KẾT LUẬN VÀ LỘ TRÌNH TRIỂN KHAI**

Báo cáo nghiên cứu này đã thiết lập một bộ khung kỹ thuật toàn diện để xây dựng ứng dụng Rubik thông minh đạt chuẩn hiệu năng cao. Bằng cách kết hợp **Kiến trúc Tính toán Lai** (C++ Solver \+ Flutter UI), **Tối ưu hóa Giao thức IoT** (MTU Negotiation \+ Jitter Buffer), và **Toán học Chuyển động Tiên tiến** (Quaternion SLERP \+ Kalman Filter), chúng ta có thể vượt qua các giới hạn phần cứng của thiết bị di động để mang lại trải nghiệm 60 FPS mượt mà.

### **Lộ Trình Triển Khai Kiến Nghị (Roadmap)**

1. **Giai đoạn 1 (Core Engine):** Phát triển module min2phase C++ và thiết lập cơ chế Persistent Isolate với tính năng Serialization/Caching. Đảm bảo thời gian khởi tạo nóng (Warm Start) \< 50ms.  
2. **Giai đoạn 2 (Connectivity):** Xây dựng Driver BLE đa hình. Triển khai đàm phán MTU 512 bytes trên Android và cơ chế Handshake lấy MAC Address trên iOS cho GAN Cube.  
3. **Giai đoạn 3 (Motion Engine):** Cài đặt bộ lọc Kalman và nội suy SLERP. Tinh chỉnh ma trận nhiễu $Q$ và $R$ thông qua thực nghiệm trên thiết bị thật để cân bằng giữa độ trễ và độ mượt.  
4. **Giai đoạn 4 (Visual & UX):** Hoàn thiện hệ thống render Native Matrix4 với Z-Sorting. Tích hợp các mẫu thiết kế Skeleton Screen và Progressive Disclosure cho các trạng thái chờ.

Sự thành công của dự án không chỉ nằm ở việc giải được khối Rubik, mà ở việc biến quá trình giải đó thành một trải nghiệm công nghệ liền mạch, nơi ranh giới giữa vật lý và kỹ thuật số bị xóa nhòa.

---

*(Hết báo cáo)*

#### **Works cited**

1. Nghiên cứu Luồng Nghiệp vụ & Hành trình Người dùng  
2. Nghiên cứu Giao thức Smart Cube & Bảo mật  
3. Design Strategies for Mobile Click-and-Load Waiting Scenarios \- MDPI, accessed on January 9, 2026, [https://www.mdpi.com/2076-3417/15/12/6717](https://www.mdpi.com/2076-3417/15/12/6717)  
4. Tối ưu Thuật toán Giải bằng C++  
5. How Can Smart Loading States Keep Users Engaged During Wait Times? \- Seven Square, accessed on January 9, 2026, [https://www.sevensquaretech.com/smart-loading-states-for-user-engagement/](https://www.sevensquaretech.com/smart-loading-states-for-user-engagement/)  
6. Thiết Kế Kiến Trúc Ứng Dụng Rubik  
7. Quaternion Rotation in 3D: A Solution to Gimbal Lock | by Ralf Becker \- Medium, accessed on January 9, 2026, [https://medium.com/@ratwolf/quaternion-3d-rotation-32a3de61a373](https://medium.com/@ratwolf/quaternion-3d-rotation-32a3de61a373)  
8. MeigenChou/min2phase: An implementation of Kociemba's two-phase algorithm for solving rubik's cube. (Adapted from Shuang Chen's Java code) \- GitHub, accessed on January 9, 2026, [https://github.com/MeigenChou/min2phase](https://github.com/MeigenChou/min2phase)  
9. cs0x7f/min2phase: Rubik's Cube Solver. An optimized implementation of Kociemba's two-phase algorithm. \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase](https://github.com/cs0x7f/min2phase)  
10. min2phase/src/Search.java at master \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase/blob/master/src/Search.java](https://github.com/cs0x7f/min2phase/blob/master/src/Search.java)  
11. Optimizing Flutter App Performance in 2025: A Developer's Guide | by Chandru G | Medium, accessed on January 9, 2026, [https://medium.com/@chandru1918g/optimizing-flutter-app-performance-in-2025-a-developers-guide-c2c32e6f9f21](https://medium.com/@chandru1918g/optimizing-flutter-app-performance-in-2025-a-developers-guide-c2c32e6f9f21)  
12. How to Scale Mobile Apps in 2025: Caching, Queuing, and Load Distribution Made Simple, accessed on January 9, 2026, [https://www.sidekickinteractive.com/mobile-app-strategy/caching-queuing-and-load-distribution-for-hyper-scalable-mobile-apps/](https://www.sidekickinteractive.com/mobile-app-strategy/caching-queuing-and-load-distribution-for-hyper-scalable-mobile-apps/)  
13. What's a Good App Loading Time and How Do I Achieve It?, accessed on January 9, 2026, [https://thisisglance.com/learning-centre/whats-a-good-app-loading-time-and-how-do-i-achieve-it](https://thisisglance.com/learning-centre/whats-a-good-app-loading-time-and-how-do-i-achieve-it)  
14. UX Design Patterns for Loading \- Pencil & Paper, accessed on January 9, 2026, [https://www.pencilandpaper.io/articles/ux-pattern-analysis-loading-feedback](https://www.pencilandpaper.io/articles/ux-pattern-analysis-loading-feedback)  
15. Loading indicator \- Material Design, accessed on January 9, 2026, [https://m3.material.io/components/loading-indicator/guidelines](https://m3.material.io/components/loading-indicator/guidelines)  
16. What is the jitter algorithm based on? \[help\] · Issue \#83 · Placeholder-Software/Dissonance, accessed on January 9, 2026, [https://github.com/Placeholder-Software/Dissonance/issues/83](https://github.com/Placeholder-Software/Dissonance/issues/83)  
17. Using Kalman and/or other filters to track position with IMU only : r/DSP \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/DSP/comments/1k0u3fn/using\_kalman\_andor\_other\_filters\_to\_track/](https://www.reddit.com/r/DSP/comments/1k0u3fn/using_kalman_andor_other_filters_to_track/)  
18. User Self-Motion Modulates the Perceptibility of Jitter for World-locked Objects in Augmented Reality \- Kevin Rio, accessed on January 9, 2026, [https://kevinwrio.com/files/papers/Lutwak,%20Murdison,%20&%20Rio%20(2023)%20User%20self-motion%20modulates%20the%20perceptibility%20of%20jitter%20for%20world-locked%20objects%20in%20augmented%20reality.pdf](https://kevinwrio.com/files/papers/Lutwak,%20Murdison,%20&%20Rio%20\(2023\)%20User%20self-motion%20modulates%20the%20perceptibility%20of%20jitter%20for%20world-locked%20objects%20in%20augmented%20reality.pdf)  
19. Quaternion class \- vector\_math library \- Dart API \- Flutter, accessed on January 9, 2026, [https://api.flutter.dev/flutter/package-vector\_math\_vector\_math/Quaternion-class.html](https://api.flutter.dev/flutter/package-vector_math_vector_math/Quaternion-class.html)  
20. Survey of Higher Order Rigid Body Motion Interpolation Methods for Keyframe Animation and Continuous-Time Trajectory Estimation \- Adrian Haarbach, accessed on January 9, 2026, [https://www.adrian-haarbach.de/interpolation-methods/doc/haarbach2018survey.pdf](https://www.adrian-haarbach.de/interpolation-methods/doc/haarbach2018survey.pdf)  
21. Smooth 3D rotations with Quaternions \- Pixel-in-Gene, accessed on January 9, 2026, [https://blog.pixelingene.com/2006/09/smooth-3d-rotations-with-quaternions/](https://blog.pixelingene.com/2006/09/smooth-3d-rotations-with-quaternions/)  
22. IMU Signal Processing with Kalman Filter \- Sparx Engineering, accessed on January 9, 2026, [https://sparxeng.com/blog/software/imu-signal-processing-with-kalman-filter](https://sparxeng.com/blog/software/imu-signal-processing-with-kalman-filter)  
23. Mathematical Model of an IMU Kalman Filter Assumptions Mathematical Formulation References \- Nitin J. Sanket, accessed on January 9, 2026, [https://nitinjsanket.github.io/tutorials/attitudeest/kf](https://nitinjsanket.github.io/tutorials/attitudeest/kf)  
24. Filtering IMU data with different methods (moving average, single pole low pass and Kalman) then comparing them \- GitHub, accessed on January 9, 2026, [https://github.com/keatinl1/Filter\_IMU](https://github.com/keatinl1/Filter_IMU)  
25. Extended Kalman Filter Navigation Overview and Tuning — Dev documentation \- ArduPilot, accessed on January 9, 2026, [https://ardupilot.org/dev/docs/extended-kalman-filter.html](https://ardupilot.org/dev/docs/extended-kalman-filter.html)  
26. Lộ Trình Phát Triển Ứng Dụng Rubik