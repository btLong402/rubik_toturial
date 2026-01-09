# **BÁO CÁO KỸ THUẬT CHUYÊN SÂU: CHIẾN LƯỢC KIẾN TRÚC VÀ LỘ TRÌNH TRIỂN KHAI HỆ THỐNG RUBIK THÔNG MINH TRÊN NỀN TẢNG FLUTTER**

## **1\. Tổng Quan Điều Hành và Kiến Trúc Hệ Thống Lai (Hybrid Architecture)**

Việc phát triển một ứng dụng Rubik đạt chuẩn thương mại trên nền tảng Flutter không đơn thuần là một bài toán phát triển giao diện người dùng (UI), mà là một thách thức kỹ thuật đa chiều, đòi hỏi sự tích hợp sâu rộng giữa đồ họa máy tính 3D thời gian thực, thuật toán tổ hợp hiệu năng cao, giao thức mạng IoT độ trễ thấp và thị giác máy tính (Computer Vision). Dựa trên phân tích từ báo cáo kỹ thuật ban đầu 1 và các tài liệu nghiên cứu mở rộng, bản báo cáo này đề xuất một **Kiến Trúc Hệ Thống Lai (Hybrid Compute Architecture)**. Trong mô hình này, Flutter đóng vai trò là lớp điều phối giao diện và quản lý trạng thái, trong khi các tác vụ tính toán nặng được ủy quyền xuống lớp Native (C/C++) thông qua cơ chế FFI (Foreign Function Interface) để đảm bảo hiệu năng tối ưu.

Sự phức tạp cốt lõi của dự án nằm ở việc đồng bộ hóa trạng thái giữa ba nguồn dữ liệu bất đồng bộ: trạng thái ảo trong mô hình mô phỏng 3D, trạng thái vật lý từ Smart Cube thông qua giao thức Bluetooth Low Energy (BLE), và trạng thái hình ảnh thu nhận từ Camera. Để giải quyết vấn đề này, kiến trúc phần mềm phải tuân thủ nghiêm ngặt nguyên tắc bất biến (immutability) và sử dụng mô hình luồng cách ly (Isolate) của Dart để ngăn chặn hiện tượng nghẽn giao diện (UI jank) khi xử lý các thuật toán tìm kiếm lời giải hoặc xử lý ảnh.

### **Chiến Lược Quản Lý Trạng Thái và Đa Luồng**

Hệ thống cần áp dụng mô hình quản lý trạng thái phản ứng (reactive state management) với flutter\_riverpod.1 State của khối Rubik không chỉ là một mảng dữ liệu tỉnh mà là một luồng (stream) liên tục các sự kiện thay đổi. Việc sử dụng Riverpod cho phép ứng dụng lắng nghe các luồng dữ liệu từ BLE và Camera, tự động kích hoạt cập nhật UI chỉ ở những thành phần cần thiết, giúp tối ưu hóa chu trình render. Quan trọng hơn, để đạt được mục tiêu 60 FPS (khung hình/giây) trên các thiết bị di động tầm trung, các tác vụ tính toán nặng như giải thuật Kociemba hoặc xử lý ảnh OpenCV bắt buộc phải được thực thi trên các Isolates riêng biệt.2 Cơ chế Isolate trong Dart cung cấp môi trường bộ nhớ riêng biệt, giúp các tác vụ này chạy song song thực sự mà không tranh chấp tài nguyên với luồng UI chính, một yếu tố sống còn cho trải nghiệm người dùng mượt mà.

## ---

**2\. Phân Hệ I: Mô Phỏng 3D Hiệu Năng Cao và Tương Tác Người Dùng**

Phân hệ hiển thị 3D đóng vai trò trung tâm trong trải nghiệm người dùng, yêu cầu khả năng phản hồi tức thì với các thao tác chạm và khả năng hiển thị trạng thái khối Rubik một cách chân thực.

### **2.1 Đánh Giá và Lựa Chọn Công Nghệ Render**

Dựa trên phân tích kỹ thuật, có hai hướng tiếp cận chính: sử dụng thư viện nạp mô hình flutter\_cube hoặc xây dựng hệ thống render thủ công bằng Matrix4 widget.1

**Bảng so sánh kỹ thuật các giải pháp Render 3D:**

| Tiêu chí | flutter\_cube (Object Loader) | Native Transform (Matrix4) | Kiến nghị |
| :---- | :---- | :---- | :---- |
| **Độ chân thực** | Cao (Hỗ trợ Texture, Light, Mesh phức tạp) | Thấp/Trung bình (Phẳng, giả lập 3D) | flutter\_cube cho Replay/Visualizer |
| **Hiệu năng** | Trung bình (Render CPU/GPU qua OpenGL ES) | Rất cao (Tối ưu hóa bởi Skia/Impeller) | Matrix4 cho Timer/Interactive |
| **Kiểm soát chi tiết** | Khó (Cần quản lý Mesh Hierarchy phức tạp) | Dễ (Quản lý Widget Tree) | Tùy ngữ cảnh sử dụng |
| **Tương tác chạm** | Phức tạp (Raycasting thủ công) | Dễ (GestureDetector có sẵn) | Matrix4 cho tương tác trực tiếp |

Dựa trên yêu cầu về một ứng dụng toàn diện, chiến lược tối ưu là sử dụng **flutter\_cube** nhưng được tùy biến sâu vào lớp Object để quản lý các khối con (cubies).1

### **2.2 Kỹ Thuật Xây Dựng Cấu Trúc Khối Rubik Động**

Một khối Rubik 3x3 không phải là một mô hình đơn nhất mà là một tập hợp của 27 khối con (26 khối hiển thị và 1 khối tâm ảo). Việc nạp một file .obj duy nhất là không đủ vì không thể xoay từng mặt riêng biệt.

**Quy trình xây dựng Scene Graph:**

1. **Khởi tạo:** Nạp 26 instances của model cubie.obj. Mỗi instance được gán một tọa độ ban đầu (ví dụ: x, y, z từ \-1 đến 1\) và texture tương ứng cho các mặt.  
2. **Cơ chế Nhóm (Parenting):** Để thực hiện một phép xoay (ví dụ: mặt Phải \- R), hệ thống cần xác định danh sách các cubie thuộc mặt này (các cubie có tọa độ x \> 0.5).  
3. **Xử lý Xoay:**  
   * Tạo một Object ảo làm trục xoay (Pivot) tại tâm (0,0,0).  
   * Tạm thời gán (re-parent) 9 cubie mục tiêu làm con của Pivot này.  
   * Thực hiện hoạt ảnh xoay Pivot 90 độ.  
   * Sau khi kết thúc hoạt ảnh, tính toán lại ma trận biến đổi thế giới (World Transform Matrix) cho từng cubie, gán lại chúng về gốc (Root) và xóa Pivot.1

Việc sử dụng Quaternion thay vì Euler Angles (Pitch, Yaw, Roll) là bắt buộc để tránh hiện tượng "Khóa Gimbal" (Gimbal Lock) khi người dùng xoay khối theo nhiều trục liên tiếp.9 Công thức cập nhật trạng thái quay phải dựa trên phép nhân Quaternion: $Q\_{new} \= Q\_{rotation} \\times Q\_{current}$.7

### **2.3 Tối Ưu Hóa Tương Tác Cảm Ứng**

Hệ thống cần ánh xạ cử chỉ 2D trên màn hình sang không gian 3D. Sử dụng GestureDetector để bắt sự kiện onPanUpdate. Vector di chuyển của ngón tay $(\\Delta x, \\Delta y)$ sẽ được chiếu lên mặt phẳng camera để xác định trục xoay vuông góc. Kỹ thuật Raycasting (bắn tia) cần được cài đặt để xác định chính xác mặt nào của khối Rubik đang được người dùng chạm vào, từ đó quyết định lớp (layer) nào sẽ xoay.11

## ---

**3\. Phân Hệ II: Tích Hợp Thuật Toán Giải (FFI Solver Implementation)**

Trái tim trí tuệ của ứng dụng là khả năng tìm ra lời giải tối ưu. Các thuật toán viết bằng Dart thuần túy (như gói cuber) thường gặp vấn đề về hiệu năng do cơ chế Garbage Collection và tốc độ thực thi của máy ảo.1 Giải pháp bắt buộc là sử dụng thư viện C++ qua Dart FFI.

### **3.1 Lựa Chọn Thuật Toán và Thư Viện Nguồn**

Thuật toán Hai Giai Đoạn của Kociemba (Two-Phase Algorithm) là tiêu chuẩn vàng hiện nay. Thư viện C++ tối ưu nhất được đề xuất là **min2phase** hoặc **rob-twophase**.13 Các thư viện này sử dụng bảng cắt tỉa (pruning tables) khổng lồ để giảm không gian tìm kiếm, cho phép tìm lời giải dưới 20 bước trong thời gian miligiây.

### **3.2 Quy Trình Tích Hợp Dart FFI (Chi Tiết Kỹ Thuật)**

Để tích hợp mã nguồn C++ vào Flutter, cần tuân thủ quy trình thiết lập FFI nghiêm ngặt để đảm bảo tính ổn định và đa nền tảng.13

#### **Bước 1: Chuẩn Bị Mã Nguồn Native (C Wrapper)**

Dart FFI tương tác tốt nhất với giao diện C (C API) thay vì C++ Classes. Do đó, cần viết một lớp bao (wrapper) bằng C++ nhưng xuất khẩu dưới dạng C (extern "C").17

C++

// solver\_wrapper.cpp  
\#**include** "min2phase/search.h"  
\#**include** \<cstring\>  
\#**include** \<cstdlib\>

extern "C" {  
    // Hàm khởi tạo bảng Pruning (chạy 1 lần khi khởi động app)  
    void init\_solver\_tables() {  
        min2phase::init();  
    }

    // Hàm giải: Nhận chuỗi trạng thái, trả về chuỗi lời giải  
    // Input: "DUUBULDBFRBFRRULLL..." (54 ký tự màu/mặt)  
    char\* solve\_cube\_ffi(char\* facelets) {  
        std::string solution \= min2phase::solve(facelets);  
          
        // Cấp phát bộ nhớ cho chuỗi kết quả để trả về Dart  
        // Dart chịu trách nhiệm giải phóng bộ nhớ này sau khi dùng  
        char\* result \= (char\*)malloc(solution.length() \+ 1);  
        strcpy(result, solution.c\_str());  
        return result;  
    }

    // Hàm giải phóng bộ nhớ  
    void free\_solution\_memory(char\* ptr) {  
        free(ptr);  
    }  
}

*Phân tích:* Việc cấp phát bộ nhớ động (malloc) bên C++ và giải phóng bên Dart (hoặc gọi ngược lại C++ để giải phóng) là cực kỳ quan trọng để tránh rò rỉ bộ nhớ (memory leaks).19

#### **Bước 2: Biên Dịch Thư Viện Động**

* **Android:** Sử dụng CMake để biên dịch thành libmin2phase.so. Cần cấu hình CMakeLists.txt để bao gồm các file nguồn của min2phase.20  
* **iOS:** Cấu hình Podspec hoặc thêm trực tiếp vào Xcode để biên dịch thành min2phase.framework hoặc liên kết tĩnh bên trong Runner.21

#### **Bước 3: Tạo Binding trong Dart**

Sử dụng gói ffigen để tự động tạo binding từ file header .h của lớp bao, hoặc viết thủ công để kiểm soát tốt hơn.13

Dart

// solver\_bindings.dart  
typedef SolveFuncNative \= Pointer\<Utf8\> Function(Pointer\<Utf8\> facelets);  
typedef SolveFuncDart \= Pointer\<Utf8\> Function(Pointer\<Utf8\> facelets);

class SolverBridge {  
  late DynamicLibrary \_lib;  
  late SolveFuncDart \_solve;

  SolverBridge() {  
    \_lib \= Platform.isAndroid   
     ? DynamicLibrary.open('libmin2phase.so')   
      : DynamicLibrary.process(); // iOS uses static linking usually  
        
    \_solve \= \_lib.lookup\<NativeFunction\<SolveFuncNative\>\>('solve\_cube\_ffi').asFunction();  
  }

  String solve(String facelets) {  
    // Chuyển đổi String Dart \-\> C String  
    final cStr \= facelets.toNativeUtf8();  
    final resultPtr \= \_solve(cStr);  
    final result \= resultPtr.toDartString();  
      
    // Giải phóng bộ nhớ  
    malloc.free(cStr);  
    // Cần gọi hàm C để free resultPtr nếu nó được malloc bên C  
    return result;  
  }  
}

### **3.3 Tối Ưu Hóa Hiệu Năng**

Việc khởi tạo bảng Pruning của min2phase có thể tốn từ 200ms đến vài giây tùy thiết bị và cấu hình bộ nhớ (khoảng 2MB \- 40MB tùy mức độ tối ưu).23 Do đó, việc khởi tạo này **tuyệt đối không** được thực hiện trên luồng UI. Cần sử dụng hàm Isolate.run() hoặc compute() để đẩy việc khởi tạo và giải toán sang luồng phụ.4

## ---

**4\. Phân Hệ III: Kết Nối IoT và Giao Thức Bluetooth (BLE)**

Kết nối với Smart Cube (như GAN, GoCube) biến ứng dụng thành công cụ luyện tập thực tế. Thách thức lớn nhất ở đây là sự phân mảnh giao thức và cơ chế mã hóa bảo mật của các hãng.

### **4.1 Quản Lý Kết Nối BLE**

Thư viện flutter\_blue\_plus là lựa chọn hàng đầu nhờ khả năng hỗ trợ đàm phán MTU (Maximum Transmission Unit) và xử lý ngắt kết nối ổn định.26

Chiến lược tối ưu hóa thông lượng (Throughput):  
Các khối Smart Cube gửi dữ liệu vị trí (gyroscope) với tần suất cao (60Hz+). Gói tin mặc định của BLE chỉ khoảng 20-23 bytes. Để đảm bảo không bị mất gói tin, ngay sau khi kết nối, ứng dụng cần yêu cầu tăng kích thước MTU:  
await device.requestMtu(512); (Chỉ áp dụng cho Android, iOS tự động đàm phán nhưng thường đạt mức tối ưu nếu thiết bị hỗ trợ).12

### **4.2 Kỹ Thuật Đảo Ngược (Reverse Engineering) Giao Thức GAN Cube**

Dòng GAN Cube (356i, 12ui, v.v.) sử dụng giao thức mã hóa AES-128 phức tạp để bảo vệ dữ liệu. Việc giải mã đòi hỏi quy trình kỹ thuật chính xác.1

#### **Quy Trình Dẫn Xuất Khóa (Key Derivation)**

Khóa giải mã không cố định mà được sinh ra từ địa chỉ MAC của khối Rubik và một chuỗi Salt cố định.

1. **Thách thức trên iOS:** iOS ẩn địa chỉ MAC thực của thiết bị BLE và thay bằng UUID ngẫu nhiên. Điều này làm hỏng quy trình sinh khóa dựa trên MAC.28  
2. **Giải pháp:** Cần quét Manufacturer Data trong gói tin quảng cáo (Advertising Packet) hoặc thực hiện một handshake đặc biệt để khối tự báo cáo ID phần cứng của nó. Một số triển khai tham khảo từ cộng đồng (gan-web-bluetooth) cho thấy việc brute-force hoặc sử dụng các đặc điểm (characteristics) không mã hóa để lấy thông tin này.30

#### **Giải Mã AES-128**

Gói tin dữ liệu từ GAN Cube (thường là 20 bytes) chứa trạng thái các mặt và quaternion. Dữ liệu này được mã hóa AES-128 (chế độ ECB hoặc CBC).

* **Thư viện Dart:** Sử dụng pointycastle hoặc encrypt để thực hiện giải mã.  
* **Cấu trúc khóa:** Khóa (Key) và Vector Khởi tạo (IV) được dẫn xuất từ MAC và Salt. Cần tham khảo kỹ mã nguồn mở như gan-web-bluetooth để lấy đúng giá trị Salt cho từng đời máy (Gen2, Gen3).30

**Cấu trúc dữ liệu sau giải mã:**

* Các byte đầu: Biểu diễn trạng thái xoay (Face Turn).  
* Các byte sau: Biểu diễn Quaternion $(x, y, z, w)$ dưới dạng số nguyên có dấu (int16), cần chia cho một hệ số tỉ lệ để ra giá trị thực.10

## ---

**5\. Phân Hệ IV: Thị Giác Máy Tính (Computer Vision Pipeline)**

Tính năng quét camera để nhập trạng thái khối Rubik yêu cầu một đường ống xử lý ảnh (Image Processing Pipeline) hiệu năng cao, chính xác và chịu được các điều kiện ánh sáng khác nhau.

### **5.1 Kiến Trúc Xử Lý Ảnh với opencv\_dart**

Việc xử lý ảnh bằng Dart thuần túy là bất khả thi về mặt hiệu năng. opencv\_dart là giải pháp tối ưu, cho phép gọi trực tiếp các hàm C++ của OpenCV từ Dart.33

**Luồng dữ liệu (Data Pipeline):**

1. **Thu nhận ảnh:** Sử dụng CameraImage từ gói camera của Flutter. Định dạng dữ liệu thường là YUV420 (Android) hoặc BGRA8888 (iOS).  
2. **Chuyển đổi định dạng (Format Conversion):** Việc chuyển đổi YUV sang RGB/BGR để OpenCV xử lý là rất tốn kém tài nguyên CPU. Cần thực hiện việc này trong mã C++ thông qua FFI hoặc sử dụng các hàm tối ưu hóa SIMD nếu có thể.35

### **5.2 Thuật Toán Nhận Diện và Trích Xuất Màu**

Quy trình nhận diện không chỉ đơn giản là đọc giá trị pixel mà phải trải qua nhiều bước lọc nhiễu và phân tích hình học.1

#### **Bước 1: Phát Hiện Biên và Contours**

* **Tiền xử lý:** Chuyển ảnh xám (Grayscale) \-\> Làm mờ (Gaussian Blur) để giảm nhiễu hạt.  
* **Canny Edge Detection:** Sử dụng cv.Canny() để tìm các cạnh sắc nét.39  
* **Tìm Contours:** cv.findContours() để lấy danh sách các đường bao.  
* **Lọc Ứng Viên:** Duyệt qua các contours, sử dụng cv.approxPolyDP() để xấp xỉ đa giác. Chỉ giữ lại các contour có 4 đỉnh (hình tứ giác), lồi (convex), và có diện tích nằm trong ngưỡng cho phép (loại bỏ nhiễu nhỏ hoặc viền màn hình).41 Mục tiêu là tìm được 9 ô vuông trên một mặt.

#### **Bước 2: Phân Cụm Màu Sắc (Color Clustering) với K-Means**

Đây là bước đột phá so với phương pháp so sánh ngưỡng tĩnh (static thresholding). Ánh sáng môi trường (vàng, trắng, tối) làm thay đổi hoàn toàn giá trị RGB.

* **Giải pháp:** Thay vì so sánh if (R \> 200\) \-\> Red, ta thu thập giá trị màu trung bình (Average Color) của 9 ô vuông tìm được (cộng thêm màu của các mặt khác nếu quét liên tục).  
* **K-Means:** Sử dụng thuật toán K-Means Clustering (cv.kmeans trong OpenCV) để gom các mẫu màu thu được thành 6 cụm (clusters) đại diện cho 6 màu của khối Rubik.1  
* **Chuyển đổi không gian màu:** Nên chuyển đổi ảnh sang không gian màu **CIELAB** (Lab) trước khi chạy K-Means. Không gian Lab được thiết kế để tương đồng với cảm nhận màu sắc của mắt người, giúp phân biệt tốt hơn các màu sắc dưới điều kiện ánh sáng phức tạp so với RGB hay HSV.45

### **5.3 Tối Ưu Hóa Hiệu Năng Luồng Camera**

Xử lý ảnh trên mỗi khung hình (30fps) là quá tải. Chiến lược tối ưu:

* **Throttle:** Chỉ xử lý 1 khung hình mỗi 200-500ms.  
* **Isolate:** Toàn bộ quá trình từ imdecode, Canny đến KMeans phải chạy trong một Isolate riêng. Kết quả trả về cho UI chỉ là tọa độ các ô vuông và màu sắc đã nhận diện để vẽ lớp phủ (overlay).35

## ---

**6\. Lộ Trình Triển Khai Chi Tiết (Roadmap)**

Dựa trên phân tích trên, lộ trình triển khai được chia thành 4 giai đoạn chính:

### **Giai đoạn 1: Nền Tảng và Mô Phỏng 3D (Tuần 1-4)**

* **Thiết lập dự án:** Cấu trúc thư mục theo Clean Architecture, cài đặt flutter\_riverpod.  
* **Module 3D:**  
  * Tích hợp flutter\_cube.  
  * Tách mô hình 3D thành 27 objects riêng biệt.  
  * Viết logic xoay mặt: Nhóm cubies \-\> Xoay Pivot \-\> Cập nhật Transform \-\> Ungroup.  
  * Cài đặt GestureDetector để ánh xạ thao tác vuốt sang lệnh xoay 3D.

### **Giai đoạn 2: Tích Hợp Solver C++ (Tuần 5-7)**

* **Biên dịch:** Tải mã nguồn min2phase, viết file wrapper.cpp với extern "C". Biên dịch ra .so (Android) và .dylib (iOS).  
* **Dart FFI:** Dùng ffigen tạo binding.  
* **Isolates:** Viết hàm compute() để gọi solver. Test hiệu năng tìm lời giải trên thiết bị thật.  
* **Mapping:** Viết hàm chuyển đổi trạng thái từ mô hình 3D (Dart Objects) sang chuỗi ký tự định dạng Facelet của Kociemba.

### **Giai đoạn 3: Kết Nối Bluetooth Smart Cube (Tuần 8-11)**

* **BLE Scanner:** Sử dụng flutter\_blue\_plus để quét thiết bị.  
* **Protocol:** Bắt đầu với GoCube (dễ, không mã hóa) để kiểm chứng luồng dữ liệu.  
* **GAN Support:** Triển khai giải mã AES-128. Xây dựng bảng tra cứu Salt cho các dòng GAN Cube phổ biến.  
* **Sync:** Đồng bộ trạng thái vật lý lên mô hình 3D thời gian thực (sử dụng Quaternion từ gói tin BLE).

### **Giai đoạn 4: Computer Vision (Tuần 12-16)**

* **Setup OpenCV:** Tích hợp opencv\_dart.  
* **Pipeline:** Xây dựng luồng xử lý ảnh trong Isolate.  
* **Thuật toán:** Cài đặt Canny Edge Detection và lọc Contours.  
* **Color Recognition:** Cài đặt K-Means clustering trên không gian màu CIELAB.  
* **UX:** Vẽ lớp phủ AR lên màn hình camera hướng dẫn người dùng xoay khối để quét đủ các mặt.

## **7\. Kết Luận**

Dự án phát triển ứng dụng Rubik trên Flutter là một bài toán tổng hợp phức tạp nhưng hoàn toàn khả thi với các công cụ hiện đại. Chìa khóa thành công nằm ở việc **tách biệt luồng xử lý**: giữ cho luồng UI của Flutter luôn nhẹ nhàng bằng cách đẩy toàn bộ các tác vụ tính toán nặng (Giải thuật, Xử lý ảnh, Giải mã BLE) xuống tầng Native C++ thông qua FFI và quản lý chúng bằng Isolates. Sự kết hợp giữa flutter\_cube cho hiển thị, min2phase cho trí tuệ nhân tạo, và opencv\_dart cho thị giác máy tính sẽ tạo nên một ứng dụng có hiệu năng và trải nghiệm người dùng vượt trội.

#### **Works cited**

1. Phát triển ứng dụng Rubik bằng Flutter  
2. Understanding K-Means Clustering \- OpenCV-Python Tutorials \- Read the Docs, accessed on January 9, 2026, [https://opencv24-python-tutorials.readthedocs.io/en/latest/py\_tutorials/py\_ml/py\_kmeans/py\_kmeans\_understanding/py\_kmeans\_understanding.html](https://opencv24-python-tutorials.readthedocs.io/en/latest/py_tutorials/py_ml/py_kmeans/py_kmeans_understanding/py_kmeans_understanding.html)  
3. 13 best practices for Flutter performance optimization \- Somnio Software, accessed on January 9, 2026, [https://somniosoftware.com/blog/13-best-practices-for-flutter-performance-optimization](https://somniosoftware.com/blog/13-best-practices-for-flutter-performance-optimization)  
4. Flutter Isolates: A Comprehensive Guide | by Shirsh Shukla \- Medium, accessed on January 9, 2026, [https://shirsh94.medium.com/flutter-isolates-a-comprehensive-guide-ce18ed94b2b5](https://shirsh94.medium.com/flutter-isolates-a-comprehensive-guide-ce18ed94b2b5)  
5. setRotationMatrix function \- flutter\_cube library \- Dart API \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/documentation/flutter\_cube/latest/flutter\_cube/setRotationMatrix.html](https://pub.dev/documentation/flutter_cube/latest/flutter_cube/setRotationMatrix.html)  
6. zesage/flutter\_cube: A Flutter 3D widget that renders Wavefront's object files. \- GitHub, accessed on January 9, 2026, [https://github.com/zesage/flutter\_cube](https://github.com/zesage/flutter_cube)  
7. Rotating object along all 3 axes to map to the player's camera LookAt vector, accessed on January 9, 2026, [https://stackoverflow.com/questions/28977655/rotating-object-along-all-3-axes-to-map-to-the-players-camera-lookat-vector](https://stackoverflow.com/questions/28977655/rotating-object-along-all-3-axes-to-map-to-the-players-camera-lookat-vector)  
8. Rotating the parent object along the child object, when changing the rotation of the child object. : r/Unity3D \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/Unity3D/comments/1d39ofk/rotating\_the\_parent\_object\_along\_the\_child\_object/](https://www.reddit.com/r/Unity3D/comments/1d39ofk/rotating_the_parent_object_along_the_child_object/)  
9. how can I rotate the ball continuously at a specific angle using flutter\_cube? \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/78585095/how-can-i-rotate-the-ball-continuously-at-a-specific-angle-using-flutter-cube](https://stackoverflow.com/questions/78585095/how-can-i-rotate-the-ball-continuously-at-a-specific-angle-using-flutter-cube)  
10. cubing.js/src/cubing/bluetooth/smart-puzzle/gan.ts at main · cubing/cubing.js · GitHub, accessed on January 9, 2026, [https://github.com/cubing/cubing.js/blob/main/src/cubing/bluetooth/smart-puzzle/gan.ts](https://github.com/cubing/cubing.js/blob/main/src/cubing/bluetooth/smart-puzzle/gan.ts)  
11. 3D Classic Games with Flutter \- Medium, accessed on January 9, 2026, [https://medium.com/@ibrahim.tabba/3d-classic-games-with-flutter-44cb9422706](https://medium.com/@ibrahim.tabba/3d-classic-games-with-flutter-44cb9422706)  
12. Advanced BLE Development with Flutter Blue Plus | by Sparkleo \- Medium, accessed on January 9, 2026, [https://medium.com/@sparkleo/advanced-ble-development-with-flutter-blue-plus-ec6dd17bf275](https://medium.com/@sparkleo/advanced-ble-development-with-flutter-blue-plus-ec6dd17bf275)  
13. C interop using dart:ffi, accessed on January 9, 2026, [https://dart.dev/interop/c-interop](https://dart.dev/interop/c-interop)  
14. k\_means\_cluster | Dart package \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/packages/k\_means\_cluster](https://pub.dev/packages/k_means_cluster)  
15. efrantar/rob-twophase: The ultimate Rubik's Cube solving algorithm for high-speed axial robots. \- GitHub, accessed on January 9, 2026, [https://github.com/efrantar/rob-twophase](https://github.com/efrantar/rob-twophase)  
16. Using FFI in a Flutter plugin | Google Codelabs, accessed on January 9, 2026, [https://codelabs.developers.google.com/codelabs/flutter-ffigen](https://codelabs.developers.google.com/codelabs/flutter-ffigen)  
17. Integrating Native C-C++ Libraries via FFI in Flutter \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/integrating-native-c-c-libraries-via-ffi-in-flutter](https://vibe-studio.ai/insights/integrating-native-c-c-libraries-via-ffi-in-flutter)  
18. Beyond Dart: Tapping into C's Power with FFI | by AbdulMuaz Aqeel | Flutter Community, accessed on January 9, 2026, [https://medium.com/flutter-community/beyond-dart-tapping-into-cs-power-with-ffi-e3ef49990d56](https://medium.com/flutter-community/beyond-dart-tapping-into-cs-power-with-ffi-e3ef49990d56)  
19. How To Use Dart FFI For High-Performance Flutter Integrations \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/how-to-use-dart-ffi-for-high-performance-flutter-integrations](https://vibe-studio.ai/insights/how-to-use-dart-ffi-for-high-performance-flutter-integrations)  
20. Binding to native Android code using dart:ffi \- Flutter documentation, accessed on January 9, 2026, [https://docs.flutter.dev/platform-integration/android/c-interop](https://docs.flutter.dev/platform-integration/android/c-interop)  
21. Using Dart FFI to Communicate with CPP in Flutter \- GeekyAnts, accessed on January 9, 2026, [https://geekyants.com/blog/using-dart-ffi-to-communicate-with-cpp-in-flutter](https://geekyants.com/blog/using-dart-ffi-to-communicate-with-cpp-in-flutter)  
22. Binding to native iOS code using dart:ffi \- Flutter documentation, accessed on January 9, 2026, [https://docs.flutter.dev/platform-integration/ios/c-interop](https://docs.flutter.dev/platform-integration/ios/c-interop)  
23. min2phase/src/Search.java at master \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase/blob/master/src/Search.java](https://github.com/cs0x7f/min2phase/blob/master/src/Search.java)  
24. lilborgo/min2phaseCXX: Rubik's Cube Solver. An optimized implementation of Kociemba's two-phase algorithm. C++ \- GitHub, accessed on January 9, 2026, [https://github.com/lilborgo/min2phaseCXX](https://github.com/lilborgo/min2phaseCXX)  
25. Concurrency and isolates \- Flutter documentation, accessed on January 9, 2026, [https://docs.flutter.dev/perf/isolates](https://docs.flutter.dev/perf/isolates)  
26. Leveraging Flutter Blue Plus for Cross-Platform Development \- DhiWise, accessed on January 9, 2026, [https://www.dhiwise.com/post/leveraging-flutter-blue-plus-for-cross-platform-development](https://www.dhiwise.com/post/leveraging-flutter-blue-plus-for-cross-platform-development)  
27. flutter\_blue\_plus | Flutter package \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/packages/flutter\_blue\_plus](https://pub.dev/packages/flutter_blue_plus)  
28. ShakyaCsun/rubiks\_solver: A 3x3x3 Rubik's Cube solver made with Flutter \- GitHub, accessed on January 9, 2026, [https://github.com/ShakyaCsun/rubiks\_solver](https://github.com/ShakyaCsun/rubiks_solver)  
29. GAN Smart Cubes MAC address FAQ \- GitHub Gist, accessed on January 9, 2026, [https://gist.github.com/afedotov/52057533a8b27a0277598160c384ae71](https://gist.github.com/afedotov/52057533a8b27a0277598160c384ae71)  
30. min2phaseCXX/Algorithm.md at master \- GitHub, accessed on January 9, 2026, [https://github.com/lilborgo/min2phaseCXX/blob/master/Algorithm.md](https://github.com/lilborgo/min2phaseCXX/blob/master/Algorithm.md)  
31. Proof-of-Concept: extract GAN smart cube MAC address using Web Bluetooth \- GitHub Gist, accessed on January 9, 2026, [https://gist.github.com/afedotov/e94a73735edd8b69d7661017e8a76ef7](https://gist.github.com/afedotov/e94a73735edd8b69d7661017e8a76ef7)  
32. Bluetooth Smart Cube code \- GitHub Gist, accessed on January 9, 2026, [https://gist.github.com/AlphaSheep/752a19e116f5b5e823676eec4a43027f](https://gist.github.com/AlphaSheep/752a19e116f5b5e823676eec4a43027f)  
33. opencv\_dart | Flutter package \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/packages/opencv\_dart](https://pub.dev/packages/opencv_dart)  
34. rainyl/opencv\_dart: OpenCV bindings for Dart language and Flutter. Support Asynchronous Now\! \- GitHub, accessed on January 9, 2026, [https://github.com/rainyl/opencv\_dart](https://github.com/rainyl/opencv_dart)  
35. Real-Time Edge Detection in Flutter Using OpenCV (opencv\_dart) — Full Guide \+ Working Code | by Kishansakariya \- Medium, accessed on January 9, 2026, [https://medium.com/@kishansakariya0000/real-time-edge-detection-in-flutter-using-opencv-opencv-dart-full-guide-working-code-fe6946d6799e](https://medium.com/@kishansakariya0000/real-time-edge-detection-in-flutter-using-opencv-opencv-dart-full-guide-working-code-fe6946d6799e)  
36. flutter-opencv-stream-processing/tutorial.md at master \- GitHub, accessed on January 9, 2026, [https://github.com/ValYouW/flutter-opencv-stream-processing/blob/master/tutorial.md](https://github.com/ValYouW/flutter-opencv-stream-processing/blob/master/tutorial.md)  
37. exactful/rubiks-cube-face-detection \- GitHub, accessed on January 9, 2026, [https://github.com/exactful/rubiks-cube-face-detection](https://github.com/exactful/rubiks-cube-face-detection)  
38. How to detect document edges in OpenCV \- Scanbot SDK, accessed on January 9, 2026, [https://scanbot.io/techblog/document-edge-detection-with-opencv/](https://scanbot.io/techblog/document-edge-detection-with-opencv/)  
39. Edge Detection Using OpenCV, accessed on January 9, 2026, [https://opencv.org/blog/edge-detection-using-opencv/](https://opencv.org/blog/edge-detection-using-opencv/)  
40. Canny Edge Detection \- OpenCV, accessed on January 9, 2026, [https://docs.opencv.org/4.x/da/d22/tutorial\_py\_canny.html](https://docs.opencv.org/4.x/da/d22/tutorial_py_canny.html)  
41. Rubiks Cube Tracker using OpenCV \- LEGO Mindstorms Projects, accessed on January 9, 2026, [http://programmablebrick.blogspot.com/2017/02/rubiks-cube-tracker-using-opencv.html](http://programmablebrick.blogspot.com/2017/02/rubiks-cube-tracker-using-opencv.html)  
42. OpenCV Python \- Image Contours \- Tutorials Point, accessed on January 9, 2026, [https://www.tutorialspoint.com/opencv\_python/opencv\_python\_image\_contours.htm](https://www.tutorialspoint.com/opencv_python/opencv_python_image_contours.htm)  
43. K-Means Clustering in OpenCV, accessed on January 9, 2026, [https://docs.opencv.org/4.x/d1/d5c/tutorial\_py\_kmeans\_opencv.html](https://docs.opencv.org/4.x/d1/d5c/tutorial_py_kmeans_opencv.html)  
44. k-means clustering \- Wikipedia, accessed on January 9, 2026, [https://en.wikipedia.org/wiki/K-means\_clustering](https://en.wikipedia.org/wiki/K-means_clustering)  
45. Color-Based Segmentation Using K-Means Clustering \- MATLAB & Simulink Example, accessed on January 9, 2026, [https://www.mathworks.com/help/images/color-based-segmentation-using-k-means-clustering.html](https://www.mathworks.com/help/images/color-based-segmentation-using-k-means-clustering.html)  
46. CIELAB color space \- Wikipedia, accessed on January 9, 2026, [https://en.wikipedia.org/wiki/CIELAB\_color\_space](https://en.wikipedia.org/wiki/CIELAB_color_space)  
47. indragiek/DominantColor: Finding dominant colors of an image using k-means clustering, accessed on January 9, 2026, [https://github.com/indragiek/DominantColor](https://github.com/indragiek/DominantColor)  
48. Image Processing Filters in Flutter (OpenCV Integration) \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/image-processing-filters-in-flutter-(opencv-integration)](https://vibe-studio.ai/insights/image-processing-filters-in-flutter-\(opencv-integration\))