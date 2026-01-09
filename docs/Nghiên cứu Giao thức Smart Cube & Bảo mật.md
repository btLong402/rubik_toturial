# **Báo Cáo Nghiên Cứu Chuyên Sâu: Kiến Trúc Giao Thức IoT và Bảo Mật Hệ Thống Smart Cube (GAN & GoCube)**

## **1\. Tổng Quan Điều Hành và Phạm Vi Kỹ Thuật**

Trong kỷ nguyên của Internet of Things (IoT), sự chuyển dịch của các thiết bị giải trí truyền thống sang các nền tảng kết nối thông minh đã tạo ra một phân khúc thị trường độc đáo: Smart Cubes (Khối Rubik thông minh). Việc tích hợp các cảm biến quán tính (IMU), vi điều khiển (MCU) và giao thức Bluetooth Low Energy (BLE) vào một thiết bị có kích thước giới hạn và yêu cầu độ trễ cực thấp (sub-100ms) đặt ra những thách thức kỹ thuật đáng kể. Báo cáo này cung cấp một phân tích toàn diện về cơ sở hạ tầng giao thức, cơ chế bảo mật và kiến trúc phần mềm cần thiết để kết nối, giải mã và đồng bộ hóa dữ liệu từ hai dòng thiết bị hàng đầu thị trường: GAN Cube (đại diện cho mô hình bảo mật đóng) và GoCube (đại diện cho mô hình giao thức mở).1

Mục tiêu cốt lõi của nghiên cứu là xây dựng một lộ trình kỹ thuật chi tiết cho việc phát triển một kiến trúc "Driver đa thiết bị" (Multi-Device Driver Architecture) trên nền tảng Flutter. Kiến trúc này không chỉ phải giải quyết các vấn đề về phân mảnh giao thức mà còn phải xử lý các ràng buộc của hệ điều hành, đặc biệt là sự khác biệt trong quản lý BLE giữa Android và iOS. Trọng tâm phân tích bao gồm việc giải mã chuẩn mã hóa AES-128 được sử dụng bởi GAN, kỹ thuật phân tích gói tin thô (Raw Byte Parsing) của GoCube, và tối ưu hóa băng thông thông qua đàm phán MTU (Maximum Transmission Unit) sử dụng thư viện flutter\_blue\_plus.1

Phân tích chỉ ra rằng, trong khi GoCube cung cấp một giao diện giao tiếp minh bạch dựa trên cấu trúc gói tin cố định, GAN Cube lại áp dụng một lớp bảo mật phức tạp đòi hỏi quy trình dẫn xuất khóa (Key Derivation) dựa trên định danh phần cứng. Điều này đòi hỏi các giải pháp phần mềm tinh vi để vượt qua cơ chế làm mờ địa chỉ MAC của iOS, đảm bảo khả năng tương thích chéo nền tảng. Báo cáo này sẽ đi sâu vào từng lớp của ngăn xếp giao thức, từ vật lý đến ứng dụng, để cung cấp một tài liệu tham chiếu kỹ thuật đầy đủ cho các kỹ sư phần mềm và chuyên gia IoT.

## **2\. Kiến Trúc Driver Đa Thiết Bị (Multi-Device Architecture)**

### **2.1 Mẫu Thiết Kế Strategy và Lớp Trừu Tượng**

Để quản lý sự không đồng nhất giữa các giao thức của GAN và GoCube, việc áp dụng một kiến trúc nguyên khối là không khả thi và khó bảo trì. Thay vào đó, báo cáo đề xuất việc sử dụng Mẫu Thiết Kế Strategy (Strategy Pattern), hay còn gọi là kiến trúc Adapter, để trừu tượng hóa các chi tiết phần cứng cụ thể đằng sau một giao diện thống nhất.

Lớp trừu tượng cơ sở, được định nghĩa là SmartCubeDriver, sẽ quy định các hợp đồng phương thức mà mọi driver cụ thể (Concrete Driver) phải tuân thủ. Các phương thức này bao gồm connect() (kết nối), disconnect() (ngắt kết nối), calibrate() (hiệu chuẩn cảm biến), và quan trọng nhất là các luồng dữ liệu phản ứng (Reactive Streams) như moveStream (luồng di chuyển) và orientationStream (luồng định hướng). Bằng cách này, tầng ứng dụng (UI hoặc thuật toán giải) không cần quan tâm đến việc dữ liệu nguồn đến từ một gói tin AES đã giải mã của GAN hay một mảng byte thô của GoCube; nó chỉ tiêu thụ các đối tượng trạng thái đã được chuẩn hóa.1

Việc triển khai cụ thể cho từng dòng thiết bị – GanCubeDriver và GoCubeDriver – sẽ chịu trách nhiệm xử lý các đặc thù của giao thức. Ví dụ, GanCubeDriver sẽ tích hợp logic bắt tay (handshake) và giải mã AES, trong khi GoCubeDriver sẽ tập trung vào việc map các byte định danh màu sắc và tính toán checksum. Sự phân tách trách nhiệm này đảm bảo tính mở rộng, cho phép dễ dàng tích hợp các dòng thiết bị mới (như Giiker hoặc Monster Go) trong tương lai mà không làm ảnh hưởng đến logic cốt lõi của ứng dụng.

### **2.2 Quản Lý Trạng Thái và Đa Luồng với Isolates**

Xử lý dữ liệu thời gian thực từ Smart Cube là một tác vụ tiêu tốn tài nguyên CPU, đặc biệt là khi phải giải mã AES-128 ở tần số 60Hz (60 gói tin mỗi giây) đồng thời cập nhật mô hình 3D. Trong môi trường đơn luồng của Dart (Flutter), việc thực hiện các tác vụ này trên luồng chính (Main Thread) sẽ dẫn đến hiện tượng giật lag giao diện (UI Jank). Do đó, kiến trúc driver phải tận dụng Isolates – các luồng xử lý độc lập với bộ nhớ riêng biệt.1

Kiến trúc đề xuất thiết lập một "Communication Isolate" chuyên biệt. Ngay khi kết nối BLE được thiết lập, luồng dữ liệu thô (raw bytes) từ đặc tính Bluetooth sẽ được chuyển trực tiếp vào Isolate này. Bên trong Isolate, các tác vụ nặng như giải mã AES, kiểm tra checksum CRC, và chuyển đổi Quaternion sẽ được thực hiện. Chỉ kết quả cuối cùng – một đối tượng trạng thái gọn nhẹ chứa thông tin về mặt xoay và góc nghiêng – mới được gửi trở lại luồng chính qua SendPort để cập nhật UI. Mô hình này đảm bảo rằng tốc độ khung hình của ứng dụng luôn duy trì ở mức 60fps, bất kể độ phức tạp của thuật toán giải mã nền.

### **2.3 Dịch Vụ Khám Phá và Định Danh Thiết Bị**

Một thành phần quan trọng trong kiến trúc đa thiết bị là DiscoveryService (Dịch vụ Khám phá). Dịch vụ này đóng vai trò như một "Factory" (Nhà máy), chịu trách nhiệm quét môi trường xung quanh, phân tích các gói tin quảng cáo (Advertising Packets) và khởi tạo Driver tương ứng.

Việc định danh thiết bị dựa trên hai tiêu chí chính: Service UUID và Manufacturer Data.

* Đối với **GoCube**, thiết bị quảng cáo một UUID dịch vụ cụ thể là 6e400001-b5a3-f393-e0a9-e50e24dcca9e. Sự hiện diện của UUID này là dấu hiệu nhận biết duy nhất, cho phép DiscoveryService lập tức khởi tạo GoCubeDriver.1  
* Đối với **GAN Cube**, tình hình phức tạp hơn do hãng sử dụng các UUID chung (Generic) hoặc thay đổi theo firmware. Trong trường hợp này, Dịch vụ Khám phá phải phân tích sâu vào chuỗi byte trong Manufacturer Data hoặc tên thiết bị (Local Name) để xác định phiên bản giao thức (Gen2, Gen3 hay Gen4) và khởi tạo GanCubeDriver với cấu hình mã hóa phù hợp.1

#### **Bảng 1: Ma Trận Định Danh Thiết Bị**

| Thiết Bị | Service UUID Chính | Đặc Điểm Nhận Dạng Phụ | Driver Khởi Tạo |
| :---- | :---- | :---- | :---- |
| **GoCube** | 6e400001-b5a3-f393-e0a9-e50e24dcca9e | Tên bắt đầu bằng "GoCube" | GoCubeDriver |
| **Rubik's Connected** | 6e400001-b5a3-f393-e0a9-e50e24dcca9e | Tên bắt đầu bằng "Rubiks" | GoCubeDriver |
| **GAN 356i / 12ui** | 00001800... hoặc Custom | Manufacturer Data ID đặc thù | GanCubeDriver |
| **Giiker** | 0000aadb-0000-1000-8000-00805f9b34fb | UUID prefix aadb | GiikerDriver |

## **3\. Quản Lý Giao Tiếp BLE và Tối Ưu Hóa MTU**

### **3.1 Thách Thức về Phân Mảnh Dữ Liệu**

Trong chuẩn Bluetooth 4.0/4.1, kích thước MTU (Maximum Transmission Unit) mặc định là 23 bytes. Sau khi trừ đi 3 bytes cho tiêu đề giao thức ATT (Attribute Protocol), chỉ còn lại 20 bytes cho dữ liệu tải trọng (Payload). Đây là một nút thắt cổ chai nghiêm trọng đối với các Smart Cube hiện đại.

Các gói tin của GAN Cube, sau khi được mã hóa AES và đóng gói thêm các tiêu đề phụ, thường vượt quá giới hạn 20 bytes này. Nếu không có cơ chế xử lý, dữ liệu sẽ bị phân mảnh thành nhiều gói tin nhỏ, đòi hỏi phía ứng dụng phải có logic phức tạp để chờ đợi và ghép nối các mảnh lại trước khi giải mã. Điều này không chỉ làm tăng độ trễ mà còn tăng nguy cơ mất mát dữ liệu nếu một mảnh bị thất lạc trong môi trường sóng nhiễu.1

### **3.2 Chiến Lược Đàm Phán MTU với flutter\_blue\_plus**

Để giải quyết vấn đề phân mảnh, việc đàm phán tăng kích thước MTU ngay sau khi kết nối là bắt buộc. Thư viện flutter\_blue\_plus cung cấp các công cụ để thực hiện việc này, nhưng quy trình thực hiện có sự khác biệt cơ bản giữa Android và iOS do cơ chế của hệ điều hành.

Trên Android:  
Hệ điều hành Android cho phép ứng dụng (GATT Client) chủ động yêu cầu thay đổi kích thước MTU. Trong kiến trúc Driver, ngay sau khi phương thức device.connect() hoàn tất, Driver cần gọi lệnh device.requestMtu(512). Giá trị 512 bytes được khuyến nghị vì nó đủ lớn để chứa toàn bộ trạng thái của khối Rubik (bao gồm cả dữ liệu con quay hồi chuyển và trạng thái mặt) trong một gói tin duy nhất, đồng thời nằm trong giới hạn hỗ trợ của hầu hết các chip BLE 4.2+ và 5.0 hiện đại.1  
Trên iOS:  
Hệ sinh thái iOS của Apple không cho phép ứng dụng gửi yêu cầu thay đổi MTU một cách rõ ràng. Thay vào đó, iOS tự động đàm phán MTU với thiết bị ngoại vi dựa trên khả năng phần cứng của cả hai bên trong quá trình bắt tay kết nối (Connection Handshake). Do đó, việc gọi requestMtu trên iOS thường sẽ không có tác dụng hoặc bị hệ thống bỏ qua.  
Chiến lược cho Driver trên iOS là "Lắng nghe và Thích nghi". Driver cần đăng ký lắng nghe luồng sự kiện thay đổi MTU (device.mtu.listen). Khi iOS hoàn tất đàm phán và thông báo kích thước MTU mới (thường là 185 bytes hoặc cao hơn trên các iPhone đời mới), Driver mới bắt đầu gửi lệnh kích hoạt luồng dữ liệu (Notification Enable). Điều này đảm bảo rằng khối Rubik không gửi các gói tin lớn trước khi kênh truyền thông sẵn sàng.5

### **3.3 Quy Trình Kết Nối Tiêu Chuẩn**

Dựa trên các phân tích trên, quy trình kết nối chuẩn trong SmartCubeDriver được thiết kế như sau:

1. **Scan & Filter:** Quét thiết bị với bộ lọc UUID để tiết kiệm năng lượng.  
2. **Connect:** Thiết lập kết nối vật lý.  
3. **MTU Negotiation:**  
   * Nếu là Android: Gọi requestMtu(512) và chờ phản hồi.  
   * Nếu là iOS: Lắng nghe stream MTU để xác nhận kích thước kênh truyền.  
4. **Discover Services:** Khám phá bảng dịch vụ GATT.  
5. **Identify Characteristics:** Tìm các đặc tính Ghi (Write) và Thông báo (Notify) dựa trên UUID định sẵn.  
6. **Enable Notifications:** Ghi descriptor 0x0100 vào đặc tính Notify để bắt đầu nhận dữ liệu.

## **4\. Phân Tích Giao Thức GoCube (Mô Hình Không Mã Hóa)**

### **4.1 Cấu Trúc Gói Tin Thô (Raw Packet Structure)**

Giao thức của GoCube được thiết kế theo hướng minh bạch, không sử dụng mã hóa ở tầng ứng dụng. Điều này cho phép phân tích trực tiếp mảng byte nhận được từ đặc tính thông báo. Mọi thông điệp từ GoCube đều tuân theo một cấu trúc khung (Frame Structure) nhất quán, giúp đơn giản hóa việc viết trình phân tích cú pháp (Parser).1

Cấu trúc khung dữ liệu bao gồm:

* **Header (1 byte):** Luôn là 0x2A (ký tự ASCII '\*'). Đây là byte đồng bộ hóa để nhận diện điểm bắt đầu của một gói tin hợp lệ.  
* **Msg Type (1 byte):** Xác định loại thông tin chứa trong gói tin (ví dụ: Di chuyển, Trạng thái, hay Pin).  
* **Payload Length (1 byte):** Độ dài của phần dữ liệu theo sau.  
* **Payload (N bytes):** Dữ liệu thực tế.  
* **Footer (2 bytes):** Ký tự kết thúc dòng 0x0D (CR) và 0x0A (LF), tương tự như giao thức telnet cũ.2

### **4.2 Giải Mã Sự Kiện Di Chuyển (Move Events \- Type 0x01)**

Khi người dùng xoay một mặt của khối, GoCube gửi một gói tin có Msg Type là 0x01. Payload của gói tin này chứa thông tin nén về mặt vừa được xoay và chiều xoay.  
Dữ liệu thường được mã hóa trong 1 hoặc 2 bytes. Driver cần duy trì một bảng ánh xạ (Lookup Table) để chuyển đổi giá trị byte này sang ký hiệu chuẩn Rubik (Standard Notation).

* Ví dụ: Byte 0x01 có thể tương ứng với mặt "Front", và byte tiếp theo 0x01 tương ứng với chiều "Clockwise". Kết hợp lại ta có nước đi "F".  
* Trường hợp xoay đôi (Double turn) hoặc xoay ngược (Prime turn) cũng được mã hóa bằng các giá trị hex cụ thể. Việc phân tích chính xác đòi hỏi so sánh với tài liệu kỹ thuật hoặc thực nghiệm (sniffing) dữ liệu từ ứng dụng gốc.2

### **4.3 Giải Mã Định Hướng Quaternion (Orientation \- Type 0x03)**

Để hiển thị chuyển động xoay của toàn bộ khối trong không gian 3D, GoCube gửi gói tin Type 0x03 chứa dữ liệu Quaternion. Quaternion là phương pháp biểu diễn hướng trong không gian 4 chiều ($x, y, z, w$), ưu việt hơn Euler Angles vì tránh được hiện tượng "Khóa Gimbal" (Gimbal Lock).

Dữ liệu Payload của Type 0x03 bao gồm 4 giá trị số thực (float). Tuy nhiên, để tối ưu băng thông, GoCube thường không gửi trực tiếp 4 số float 32-bit (tốn 16 bytes). Thay vào đó, dữ liệu có thể được nén dưới dạng số nguyên có dấu 16-bit (Int16) hoặc dạng chuỗi ASCII tùy phiên bản firmware.  
Dựa trên tài liệu kỹ thuật 2, một số phiên bản gửi dữ liệu dưới dạng chuỗi ký tự phân tách bởi dấu \# (ví dụ: x\#y\#z\#w). Tuy nhiên, cách làm này kém hiệu quả. Phương pháp phổ biến hơn trong các thiết bị BLE là gửi 4 giá trị Int16, và Driver cần chia các giá trị này cho một hằng số tỷ lệ (Scale Factor, thường là 1000 hoặc 16384\) để thu được giá trị Quaternion chuẩn trong khoảng \[-1.0, 1.0\].2  
Công thức chuyển đổi tổng quát:

$$q\_{x} \= \\frac{Rx}{Scale}, q\_{y} \= \\frac{Ry}{Scale}, q\_{z} \= \\frac{Rz}{Scale}, q\_{w} \= \\frac{Rw}{Scale}$$

Trong đó $Rx, Ry, Rz, Rw$ là các giá trị thô đọc từ byte stream.

## **5\. Phân Tích Giao Thức GAN Cube (Mô Hình Mã Hóa AES)**

### **5.1 Cơ Chế Bảo Mật và Thách Thức**

Trái ngược với GoCube, các dòng Smart Cube của GAN (356i, 12ui, iCarry) được bảo vệ bởi lớp mã hóa AES-128. Mục đích của việc này là bảo vệ quyền sở hữu trí tuệ và ngăn chặn các ứng dụng không chính chủ kết nối vào hệ sinh thái của họ. Giao thức này đặt ra thách thức lớn nhất cho việc phát triển Driver: làm thế nào để có được khóa giải mã (Decryption Key) khi nó không được công khai.1

Phân tích sâu cho thấy khóa AES không cố định (Static Key) mà được sinh ra động (Dynamic Key) dựa trên định danh phần cứng của từng khối cụ thể. Quá trình này gọi là Dẫn Xuất Khóa (Key Derivation).

### **5.2 Thuật Toán Dẫn Xuất Khóa (Key Derivation Function \- KDF)**

Khóa giải mã AES 128-bit (16 bytes) được tạo ra bằng cách kết hợp hai thành phần:

1. **Địa chỉ MAC (Media Access Control Address):** Chuỗi 6 bytes định danh duy nhất của chip Bluetooth bên trong khối Rubik.  
2. **Khóa Muối (Salt):** Một chuỗi byte hằng số được định nghĩa trong firmware của từng dòng sản phẩm (ví dụ: dòng GAN Gen2 có Salt khác với Gen3).

Thuật toán kết hợp thường sử dụng các phép toán bitwise (XOR, Shift) để trộn MAC và Salt lại với nhau. Cụ thể, 6 bytes của MAC sẽ được chèn và biến đổi cùng với chuỗi Salt để lấp đầy 16 bytes của khóa AES. Việc đảo ngược (Reverse Engineering) thuật toán này đòi hỏi phân tích mã nguồn của ứng dụng gốc hoặc các thư viện mã nguồn mở cộng đồng như gan-web-bluetooth.8

### **5.3 Vấn Đề Ẩn MAC Address trên iOS và Giải Pháp**

Đây là rào cản kỹ thuật lớn nhất khi phát triển trên iOS. Chính sách quyền riêng tư của Apple ngăn chặn ứng dụng truy cập trực tiếp vào địa chỉ MAC thực của thiết bị BLE. Thay vào đó, CoreBluetooth cấp một UUID ngẫu nhiên (ví dụ: A1B2...) cho thiết bị, và UUID này thay đổi theo thời gian. Vì thuật toán KDF phụ thuộc vào địa chỉ MAC thực (phần cứng), việc thiếu thông tin này khiến Driver không thể tạo ra khóa đúng để giải mã.1

Giải pháp Kỹ thuật:  
Báo cáo đề xuất hai phương pháp để vượt qua hạn chế này:

1. **Khai thác Manufacturer Data:** Trong gói tin quảng cáo (Advertising Packet) mà khối Rubik phát ra trước khi kết nối, GAN thường nhúng địa chỉ MAC thực vào trường Manufacturer Data (Key 0xFF). Mặc dù iOS ẩn thuộc tính remoteId, nó vẫn cho phép đọc nội dung thô của gói quảng cáo. Driver cần phân tích (parse) chuỗi hex trong trường này để trích xuất 6 bytes địa chỉ MAC.1  
2. **Giao thức Bắt tay (Handshake Protocol):** Nếu phương pháp trên không khả thi (do iOS lọc gói tin), Driver phải thực hiện quy trình bắt tay. Driver gửi một lệnh đặc biệt (thường là byte op-code không mã hóa) yêu cầu thiết bị báo cáo thông tin hệ thống. Khối Rubik sẽ phản hồi bằng một gói tin chứa số Serial và địa chỉ MAC. Dữ liệu này sau đó được dùng làm đầu vào cho hàm KDF.1

### **5.4 Quy Trình Giải Mã AES-128**

Sau khi đã có khóa (Key), Driver thiết lập bộ giải mã AES.

* **Chế độ (Mode):** GAN Cube sử dụng chế độ ECB (Electronic Codebook) hoặc CBC (Cipher Block Chaining) tùy theo phiên bản. ECB đơn giản hơn nhưng kém an toàn hơn, tuy nhiên với dữ liệu trạng thái game, nó thường được chấp nhận.  
* **Padding:** Vì kích thước gói tin có thể không chia hết cho 16 (kích thước khối AES), việc xử lý Padding (thường là NoPadding hoặc PKCS7) là cần thiết. Driver phải đảm bảo bộ đệm đầu vào đủ độ dài trước khi đưa vào hàm decrypt.  
* **Thư viện Dart:** Sử dụng gói encrypt hoặc pointycastle. Việc khởi tạo Key và IV (nếu dùng CBC) phải chính xác tuyệt đối. Một sai lệch nhỏ trong byte khóa sẽ dẫn đến dữ liệu rác sau khi giải mã.

Dữ liệu sau giải mã sẽ có cấu trúc tương tự như gói tin thô: bao gồm tọa độ Gyroscope (để tính Quaternion), trạng thái các mặt (Face state), và mức pin.1

## **6\. Xử Lý Toán Học Quaternion và Hiển Thị 3D**

### **6.1 Chuẩn Hóa Quaternion**

Dữ liệu Quaternion nhận được từ thiết bị ($x, y, z, w$) thường là các giá trị thô từ cảm biến, có thể chứa nhiễu hoặc sai số lượng tử hóa. Trước khi sử dụng để xoay mô hình 3D, Driver phải thực hiện bước chuẩn hóa (Normalization) để đảm bảo Quaternion đơn vị (Unit Quaternion).  
Công thức chuẩn hóa:

$$Magnitude \= \\sqrt{x^2 \+ y^2 \+ z^2 \+ w^2}$$

$$x' \= \\frac{x}{Magnitude}, y' \= \\frac{y}{Magnitude}, z' \= \\frac{z}{Magnitude}, w' \= \\frac{w}{Magnitude}$$

Nếu không chuẩn hóa, mô hình 3D sẽ bị biến dạng (skew) hoặc thay đổi kích thước trong quá trình xoay.9

### **6.2 Chuyển Đổi Hệ Tọa Độ (Coordinate System Mapping)**

Hệ tọa độ của phần cứng (IMU trên mạch) thường khác với hệ tọa độ của engine render 3D (như Flutter Cube hay Unity).

* GoCube: Trục Z thường hướng lên trên.  
* Flutter 3D: Trục Y thường hướng lên trên.  
  Do đó, Driver cần một ma trận chuyển đổi hoặc hoán đổi các thành phần của Quaternion (ví dụ: đổi $y$ và $z$, đảo dấu $w$) để khớp chuyển động thực tế với chuyển động ảo. Một sai sót ở đây sẽ dẫn đến việc xoay khối Rubik vật lý sang trái nhưng mô hình ảo lại xoay xuống dưới.11

### **6.3 Xử Lý Trôi Dạt (Drift Handling) và Hiệu Chuẩn**

Cảm biến con quay hồi chuyển luôn có sai số tích lũy theo thời gian (Drift). Để khắc phục, Driver cần cung cấp tính năng "Reset Orientation". Về mặt toán học, khi người dùng nhấn Reset, Driver sẽ lưu lại Quaternion hiện tại $Q\_{current}$ làm mốc $Q\_{offset}$.  
Mọi Quaternion hiển thị sau đó sẽ được tính toán lại:

$$Q\_{display} \= Q\_{offset}^{-1} \\times Q\_{new}$$

Phép nhân Quaternion này sẽ xoay hệ trục tọa độ ảo về vị trí cân bằng tương đối so với vị trí cầm của người dùng.12

## **7\. Kết Luận và Khuyến Nghị**

Việc xây dựng ứng dụng kết nối Smart Cube trên Flutter là một bài toán đa ngành, đòi hỏi sự kết hợp nhuần nhuyễn giữa lập trình hệ thống (Bluetooth/MTU), mật mã học (AES/KDF), và toán học đồ họa (Quaternion).

Báo cáo đã xác định rõ hai hướng tiếp cận riêng biệt cho hai dòng thiết bị phổ biến. Đối với **GoCube**, thách thức nằm ở việc phân tích cú pháp byte chính xác và xử lý toán học không gian. Đối với **GAN Cube**, trọng tâm là vượt qua các rào cản bảo mật và hạn chế của hệ điều hành iOS thông qua các kỹ thuật như đọc Manufacturer Data và giải mã AES thời gian thực.

**Khuyến nghị triển khai:**

1. **Ưu tiên Kiến trúc Strategy:** Bắt buộc sử dụng để đảm bảo khả năng mở rộng.  
2. **Tối ưu hóa MTU:** Luôn yêu cầu MTU 512 bytes trên Android và lắng nghe MTU trên iOS để đảm bảo tính toàn vẹn của dữ liệu mã hóa.  
3. **Sử dụng Isolates:** Chuyển toàn bộ logic giải mã và phân tích toán học sang luồng nền để đảm bảo trải nghiệm người dùng mượt mà (60fps).  
4. **Bảo mật:** Lưu ý rằng cơ chế bảo mật của GAN dựa trên việc ẩn giấu thuật toán (Security by Obscurity). Khi mã nguồn Driver được triển khai, các khóa và thuật toán KDF sẽ nằm trong code client. Do đó, không nên coi giao thức này là an toàn tuyệt đối cho các ứng dụng yêu cầu bảo mật cao, mà chỉ xem nó là cơ chế bảo vệ quyền riêng tư cơ bản.

Báo cáo này cung cấp nền tảng lý thuyết và kỹ thuật vững chắc để đội ngũ phát triển bắt tay vào thực hiện module IoT cho dự án Smart Cube, đảm bảo tính ổn định, hiệu năng và khả năng tương thích rộng rãi.

### ---

**Phụ Lục: Bảng Tham Chiếu Kỹ Thuật**

#### **Bảng 2: So Sánh Thông Số Kỹ Thuật Giao Thức**

| Đặc Tính | GoCube / Rubik's Connected | GAN Smart Cubes (356i / 12ui) |
| :---- | :---- | :---- |
| **Giao thức Kết nối** | Bluetooth Low Energy (BLE) | Bluetooth Low Energy (BLE) |
| **Service UUID** | 6e400001-b5a3-f393-e0a9-e50e24dcca9e | 00001800... (Generic) hoặc Custom |
| **Bảo mật** | Không mã hóa (Raw Bytes) | Mã hóa AES-128 |
| **Dẫn Xuất Khóa** | N/A | Dựa trên MAC Address \+ Salt đặc thù |
| **Dữ Liệu Định Hướng** | Quaternion (Float/Int16) | Quaternion (Encrypted Int16) |
| **Xử Lý trên iOS** | Chuẩn CoreBluetooth | Cần workaround (Manufacturer Data/Handshake) |
| **Yêu Cầu MTU** | Tiêu chuẩn (20 bytes là đủ) | Cao (Cần \>20 bytes, khuyến nghị 512\) |

#### **Bảng 3: Cấu Trúc Byte Giao Thức GoCube (Dựa trên Type 0x01/0x03)**

| Offset | Trường (Field) | Mô Tả |
| :---- | :---- | :---- |
| 0x00 | Header | Cố định 0x2A (Ký tự '\*') |
| 0x01 | Length | Độ dài phần Payload |
| 0x02 | Type | 0x01 (Di chuyển), 0x02 (Trạng thái), 0x03 (Quaternion) |
| 0x03 | Payload | Dữ liệu biến đổi (Mặt xoay hoặc vector quaternion) |
| Last-2 | Checksum | Tổng kiểm tra tính toàn vẹn dữ liệu |
| Last | Footer | 0x0D 0x0A (CRLF) |

#### **Works cited**

1. Phát triển ứng dụng Rubik bằng Flutter  
2. oddpetersson/gocube-protocol: GoCube BLE Protocol Documentation \- GitHub, accessed on January 9, 2026, [https://github.com/oddpetersson/gocube-protocol](https://github.com/oddpetersson/gocube-protocol)  
3. GAN Smart Cubes MAC address FAQ \- GitHub Gist, accessed on January 9, 2026, [https://gist.github.com/afedotov/52057533a8b27a0277598160c384ae71](https://gist.github.com/afedotov/52057533a8b27a0277598160c384ae71)  
4. cropsly/flutter\_blue\_plus \- GitHub, accessed on January 9, 2026, [https://github.com/cropsly/flutter\_blue\_plus](https://github.com/cropsly/flutter_blue_plus)  
5. flutter\_blue\_plus | Flutter package \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/packages/flutter\_blue\_plus](https://pub.dev/packages/flutter_blue_plus)  
6. \[Help\]: I/flutter ( 7149): Exception: PlatformException(write\_characteristic\_error, data longer than mtu allows. dataLength: 23\> max: 20, null, null) \#0 · Issue \#493 · chipweinberger/flutter\_blue\_plus \- GitHub, accessed on January 9, 2026, [https://github.com/chipweinberger/flutter\_blue\_plus/issues/493](https://github.com/chipweinberger/flutter_blue_plus/issues/493)  
7. quaternion package \- google.golang.org/genproto/googleapis/type/quaternion \- Go Packages, accessed on January 9, 2026, [https://pkg.go.dev/google.golang.org/genproto/googleapis/type/quaternion](https://pkg.go.dev/google.golang.org/genproto/googleapis/type/quaternion)  
8. cubing.js/src/cubing/bluetooth/smart-puzzle/gan.ts at main · cubing/cubing.js · GitHub, accessed on January 9, 2026, [https://github.com/cubing/cubing.js/blob/main/src/cubing/bluetooth/smart-puzzle/gan.ts](https://github.com/cubing/cubing.js/blob/main/src/cubing/bluetooth/smart-puzzle/gan.ts)  
9. Quaternion — Godot Engine (stable) documentation in English, accessed on January 9, 2026, [https://docs.godotengine.org/en/stable/classes/class\_quaternion.html](https://docs.godotengine.org/en/stable/classes/class_quaternion.html)  
10. Quaternions — SatKit 0.4.0 documentation, accessed on January 9, 2026, [https://satellite-toolkit.readthedocs.io/v0.4.0/api/quaternion.html](https://satellite-toolkit.readthedocs.io/v0.4.0/api/quaternion.html)  
11. How do I flip two axes of a quaternion from IMU? \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/75309561/how-do-i-flip-two-axes-of-a-quaternion-from-imu](https://stackoverflow.com/questions/75309561/how-do-i-flip-two-axes-of-a-quaternion-from-imu)  
12. GoCube Support Tutorial \- Cube Orientation Sync (3D Tracking Sync) \- YouTube, accessed on January 9, 2026, [https://www.youtube.com/watch?v=zRDGjcSw9Yg](https://www.youtube.com/watch?v=zRDGjcSw9Yg)