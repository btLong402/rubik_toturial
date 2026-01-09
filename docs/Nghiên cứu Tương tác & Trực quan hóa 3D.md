# **Báo Cáo Nghiên Cứu Chuyên Sâu: Kiến Trúc Tương Tác Không Gian và Hệ Thống Trực Quan Hóa Hướng Dẫn Cho Ứng Dụng Giảng Dạy Rubik Thông Minh**

## **1\. Tổng Quan Điều Hành và Bối Cảnh Nghiên Cứu**

### **1.1. Sự Chuyển Dịch Trong Giáo Dục Tương Tác 3D**

Trong kỷ nguyên của tính toán không gian (Spatial Computing) và giáo dục số hóa, việc truyền tải kiến thức về các bài toán không gian phức tạp như khối lập phương Rubik (Rubik's Cube) đang trải qua một cuộc cách mạng. Khối Rubik, với không gian trạng thái lên tới $4.3 \\times 10^{19}$ hoán vị, không chỉ là một trò chơi trí tuệ mà còn là một bài toán chuẩn mực trong lý thuyết nhóm và trí tuệ nhân tạo.1 Tuy nhiên, khoảng cách giữa các thuật toán giải tối ưu của máy tính (như Kociemba hay IDA\*) và khả năng nhận thức của con người là rất lớn. Các chuỗi nước đi tối ưu (God's Number $\\le 20$) thường phi trực quan và không chứa đựng các mẫu hình (patterns) mà não bộ con người có thể dễ dàng ghi nhớ.1

Do đó, thách thức đặt ra cho các ứng dụng giảng dạy hiện đại không chỉ dừng lại ở việc tìm ra lời giải, mà là xây dựng một hệ thống **Tương tác & Trực quan hóa (Interaction & Visualization)** có khả năng "phiên dịch" các thuật toán máy tính thành ngôn ngữ thị giác dễ hiểu. Báo cáo này tập trung vào việc giải quyết ba bài toán cốt lõi trong trải nghiệm người dùng (UX) và kỹ thuật đồ họa:

1. **Cử chỉ (Gestures Mapping):** Làm thế nào để phân biệt chính xác ý định của người dùng trong môi trường 3D trên màn hình cảm ứng 2D, cụ thể là giữa thao tác quan sát (Orbit) và thao tác giải (Slice Rotation).  
2. **Hệ thống Chỉ dẫn Trực quan (Visual Guidance):** Thiết kế và triển khai kỹ thuật các mũi tên 3D (3D Arrows) và khối bóng ma (Ghost Cube) để giảm tải nhận thức (Cognitive Load).  
3. **Phản hồi Sai lệch (Error Feedback):** Xây dựng cơ chế phát hiện lỗi thời gian thực thông qua đồng bộ hóa phần cứng (IoT/Bluetooth) và đưa ra các hiệu chỉnh thích nghi (Adaptive Correction).

### **1.2. Mục Tiêu và Phương Pháp Tiếp Cận**

Nghiên cứu này áp dụng phương pháp tiếp cận đa ngành, kết hợp Đại số tuyến tính (Linear Algebra) cho xử lý không gian, Tâm lý học nhận thức (Cognitive Psychology) cho thiết kế chỉ dẫn, và Kỹ thuật phần mềm hệ thống (System Software Engineering) cho tối ưu hóa hiệu năng trên nền tảng di động (Flutter). Chúng tôi sẽ đi sâu phân tích các giao thức kết nối Bluetooth Low Energy (BLE) của các dòng Smart Cube phổ biến (GAN, GoCube), các thuật toán Raycasting để ánh xạ cử chỉ, và các kỹ thuật render đồ họa tiên tiến để xử lý độ trong suốt (Transparency).2

## ---

**2\. Cơ Chế Tương Tác: Ánh Xạ Cử Chỉ và Kỹ Thuật Raycasting**

Tương tác trong môi trường 3D trên màn hình 2D luôn gặp phải vấn đề về sự nhập nhằng (ambiguity) của đầu vào. Một cử chỉ vuốt ngang trên màn hình có thể được hiểu là xoay camera quanh vật thể, hoặc xoay một tầng của vật thể. Để giải quyết vấn đề này, hệ thống cần một cơ chế phân loại cử chỉ chính xác dựa trên ngữ cảnh va chạm, sử dụng kỹ thuật Raycasting (Bắn tia).

### **2.1. Cơ Sở Toán Học Của Kỹ Thuật Raycasting**

Raycasting là quá trình chiếu một tia ảo từ vị trí quan sát (Camera), đi qua điểm chạm trên màn hình (Screen Point), vào trong không gian thế giới (World Space) để xác định các vật thể bị tia này cắt qua.4

#### **2.1.1. Pipeline Chuyển Đổi Không Gian Tọa Độ**

Quá trình biến đổi một điểm chạm 2D $P\_{screen}(x, y)$ thành một tia 3D $R(O, \\vec{d})$ bao gồm các bước đảo ngược (Unprojection) qua chuỗi các ma trận biến đổi 6:

1. Normalized Device Coordinates (NDC):  
   Trước tiên, tọa độ màn hình (pixel) cần được chuẩn hóa về dải $\[-1, 1\]$ độc lập với độ phân giải thiết bị:

   $$x\_{ndc} \= \\frac{2 \\cdot x\_{screen}}{W} \- 1$$  
   $$y\_{ndc} \= 1 \- \\frac{2 \\cdot y\_{screen}}{H}$$

   Trong đó $W, H$ là chiều rộng và chiều cao của Viewport. Lưu ý trục Y thường bị đảo ngược tùy thuộc vào hệ tọa độ của Graphics API (OpenGL/Vulkan/Metal).7  
2. Clip Space sang View Space:  
   Tọa độ NDC được mở rộng thành vector 4 chiều $(x\_{ndc}, y\_{ndc}, \-1, 1)$ (với \-1 đại diện cho Near Plane) và nhân với ma trận nghịch đảo của phép chiếu (Inverse Projection Matrix, $M\_{proj}^{-1}$):

   $$P\_{view} \= M\_{proj}^{-1} \\times P\_{ndc}$$

   Sau bước này, ta thu được tọa độ trong không gian camera. Cần chuẩn hóa thành phần $w$ (perspective divide) nếu cần thiết, nhưng đối với vector hướng, ta thường đặt $w=0$.  
3. View Space sang World Space:  
   Tiếp tục nhân với ma trận nghịch đảo của Camera (Inverse View Matrix, $M\_{view}^{-1}$) để đưa về không gian thế giới:

   $$P\_{world} \= M\_{view}^{-1} \\times P\_{view}$$

   Tia Ray $R$ sẽ được định nghĩa bởi:  
   * **Gốc (Origin) $O$:** Chính là vị trí của Camera trong World Space ($M\_{view}^{-1}$ translation component).  
   * **Hướng (Direction) $\\vec{d}$:** Là vector chuẩn hóa từ Camera đến $P\_{world}$: $\\vec{d} \= \\text{normalize}(P\_{world} \- O)$.8

#### **2.1.2. Thuật Toán Kiểm Tra Giao Cắt (Intersection Tests)**

Đối với khối Rubik, việc kiểm tra giao cắt không dừng lại ở mức độ bao đóng (Bounding Box) của toàn bộ khối, mà phải đi sâu vào chi tiết từng mặt của từng viên (cubie).8

* **Ray-AABB (Axis-Aligned Bounding Box):** Đây là bước lọc sơ bộ. Hệ thống kiểm tra tia có cắt qua hộp bao của 26 viên cubie hay không. Thuật toán Slab Method thường được sử dụng vì hiệu năng cao, dựa trên việc kiểm tra giao điểm với các mặt phẳng song song với trục tọa độ.  
* Ray-Plane Intersection (Giao cắt Mặt phẳng): Khi đã xác định tia cắt qua một cubie, hệ thống cần xác định chính xác người dùng đang chạm vào mặt nào (Front, Back, Up, Down, Left, Right). Mỗi mặt của cubie là một phần của mặt phẳng vô hạn xác định bởi điểm $Q$ và pháp tuyến $\\vec{n}$. Khoảng cách $t$ từ gốc tia đến giao điểm được tính:

  $$t \= \\frac{(Q \- O) \\cdot \\vec{n}}{\\vec{d} \\cdot \\vec{n}}$$

  Nếu $\\vec{d} \\cdot \\vec{n} \\approx 0$, tia song song với mặt phẳng (không cắt). Nếu $t \> 0$, giao điểm nằm phía trước camera. Hệ thống sẽ chọn mặt có $t$ dương nhỏ nhất (gần camera nhất) làm đối tượng tương tác.7

### **2.2. Chiến Lược Phân Biệt Cử Chỉ (Gesture Mapping Logic)**

Dựa trên kết quả của Raycasting, hệ thống áp dụng máy trạng thái (State Machine) để ánh xạ cử chỉ đầu vào (onPanStart, onPanUpdate, onPanEnd) thành các lệnh điều khiển tương ứng.

#### **2.2.1. Orbit Control (Xoay Camera/Góc Nhìn)**

* **Điều kiện kích hoạt:** Raycasting trả về null hoặc khoảng cách $t$ vượt quá giới hạn (người dùng chạm vào nền/background).9  
* **Cơ chế:** Cử chỉ vuốt được ánh xạ vào góc quay của Camera quanh tâm khối Rubik.  
* Kỹ thuật Quaternion: Để tránh hiện tượng "Khóa Gimbal" (Gimbal Lock) \- tình trạng mất một bậc tự do khi hai trục xoay trùng nhau \- hệ thống sử dụng Quaternion để tích lũy các phép quay. Thay vì lưu trữ góc Euler $(\\alpha, \\beta, \\gamma)$, hệ thống duy trì một quaternion trạng thái $Q\_{current}$. Mỗi delta di chuyển trên màn hình $(\\Delta x, \\Delta y)$ được chuyển đổi thành một quaternion quay nhỏ $Q\_{delta}$ quanh trục tương ứng (trục Y cho $\\Delta x$, trục X cho $\\Delta y$). Trạng thái mới được cập nhật:

  $$Q\_{new} \= Q\_{delta} \\times Q\_{current}$$

  Điều này đảm bảo thao tác xoay luôn mượt mà và trực quan theo hướng nhìn của người dùng.2

#### **2.2.2. Slice Rotation (Xoay Mặt/Tầng Khối)**

* **Điều kiện kích hoạt:** Raycasting cắt trúng một mặt cụ thể của một cubie (ví dụ: Mặt Front của viên góc trên-phải).9  
* **Thuật toán xác định trục xoay:** Đây là phần phức tạp nhất. Một cú vuốt trên một mặt có thể mang ý nghĩa xoay theo hai trục khác nhau. Ví dụ, trên mặt Front (F), vuốt ngang nghĩa là xoay lớp E (hoặc U/D), vuốt dọc nghĩa là xoay lớp M (hoặc L/R).  
  1. **Lấy Vector Pháp Tuyến ($\\vec{n}$):** Từ kết quả Raycast, xác định pháp tuyến của mặt đang chạm (ví dụ: $\\vec{n} \= (0, 0, 1)$ cho mặt F).  
  2. **Chiếu Vector Chuyển Động:** Vector di chuyển trên màn hình 2D $\\vec{v}\_{screen}(\\Delta x, \\Delta y)$ cần được chiếu lên mặt phẳng 3D của mặt khối đang chạm để xác định hướng ưu thế.  
  3. **So sánh hướng:** So sánh vector đã chiếu với các trục cục bộ của khối Rubik. Nếu $\\vec{v}\_{projected}$ song song với trục X, kích hoạt xoay quanh trục Y (và ngược lại).  
* **Ngưỡng độ nhạy (Thresholding):** Để tránh kích hoạt nhầm khi người dùng chỉ chạm nhẹ (tap) hoặc rung tay, hệ thống áp dụng ngưỡng di chuyển tối thiểu (ví dụ: \> 10 logical pixels) trước khi khóa (lock) vào chế độ xoay mặt.9

### **2.3. Triển Khai Trên Nền Tảng Flutter**

Trong Flutter, việc xử lý cử chỉ và render 3D cần được tối ưu hóa để đảm bảo tốc độ khung hình 60fps.

| Thành phần | Công nghệ | Vai trò & Chi tiết triển khai |
| :---- | :---- | :---- |
| **Input Layer** | GestureDetector | Sử dụng onPanStart để bắt đầu Raycast, onPanUpdate để tính toán delta. behavior: HitTestBehavior.translucent để đảm bảo bắt sự kiện trên toàn màn hình.11 |
| **Physics Engine** | vector\_math (Dart) | Thư viện tính toán ma trận và vector. Các phép toán Ray-Box intersection được thực hiện tại đây. Đối với các scene phức tạp hơn, có thể offload sang C++ qua FFI, nhưng với Rubik (27 objects), Dart là đủ nhanh.9 |
| **Render Engine** | **Native Widget-Based (Pseudo-3D)** | Thay vì dùng engine 3D đầy đủ (như Unity), phương pháp sử dụng Transform widget kết hợp Matrix4 được đề xuất cho các ứng dụng Flutter thuần túy. Mỗi mặt cubie là một Widget Container. Raycasting lúc này trở thành việc kiểm tra HitTest trên cây Widget, đơn giản hóa toán học nhưng yêu cầu quản lý Z-index thủ công.9 |
| **Scene Graph** | flutter\_cube (Optional) | Nếu sử dụng thư viện flutter\_cube, Raycasting phải được thực hiện trên Mesh (lưới đa giác). Điều này chính xác hơn về mặt hình học nhưng tốn kém tài nguyên CPU hơn.9 |

**Kết luận về Tương tác:** Sự thành công của UX phụ thuộc vào độ trễ thấp giữa cử chỉ và phản hồi. Việc sử dụng Quaternion cho xoay camera và thuật toán Raycasting dựa trên pháp tuyến cho xoay mặt là tiêu chuẩn vàng để đạt được sự tự nhiên trong thao tác.

## ---

**3\. Hệ Thống Chỉ Dẫn Trực Quan: Mũi Tên 3D và Ghost Cube**

Trong giáo dục kỹ năng vận động tinh (fine motor skills) như giải Rubik, văn bản hướng dẫn là không đủ. Hệ thống cần "vẽ" ra suy nghĩ. Hai công cụ mạnh mẽ nhất là Mũi tên 3D (chỉ hướng tương lai gần) và Ghost Cube (chỉ trạng thái tương lai xa/đích đến).

### **3.1. Thiết Kế và Render Mũi Tên 3D (3D Curved Arrows)**

Mũi tên trong không gian Rubik không phải là đường thẳng mà là các cung tròn (Arc) ôm theo quỹ đạo xoay của các lớp.

#### **3.1.1. Toán Học Đường Cong Tham Số (Parametric Equations)**

Để vẽ một mũi tên đại diện cho thao tác xoay mặt Phải (R) một góc 90 độ ($\\pi/2$), chúng ta sử dụng phương trình tham số của đường tròn trong không gian 3D.1

Giả sử trục xoay là trục X, tâm xoay là gốc tọa độ $(0,0,0)$, bán kính quỹ đạo là $r$. Phương trình tham số $P(t)$ cho thân mũi tên được định nghĩa như sau:

$$P(t) \= \\begin{bmatrix} x(t) \\\\ y(t) \\\\ z(t) \\end{bmatrix} \= \\begin{bmatrix} \\text{offset}\_x \\\\ r \\cdot \\cos(t) \\\\ r \\cdot \\sin(t) \\end{bmatrix}, \\quad t \\in \[t\_{start}, t\_{end}\]$$

* **Offset:** Khoảng cách tịnh tiến để mũi tên "nổi" lên trên bề mặt khối, tránh hiện tượng Z-fighting (tranh chấp độ sâu) với các mặt của khối.14  
* **Tham số $t$:** Xác định độ dài cung. Với xoay 90 độ, $\\Delta t \= \\pi/2$. Chiều quay (cùng hay ngược chiều kim đồng hồ) được quyết định bởi dấu của bước nhảy $t$ hoặc thứ tự $t\_{start}, t\_{end}$.

#### **3.1.2. Định Hướng và Hình Học Đầu Mũi Tên (Arrowhead Geometry)**

Đầu mũi tên phải luôn hướng theo tiếp tuyến của đường cong tại điểm kết thúc. Vector tiếp tuyến $\\vec{T}(t)$ được tính bằng đạo hàm bậc nhất của phương trình tham số 1:

$$\\vec{T}(t) \= P'(t) \= \\begin{bmatrix} 0 \\\\ \-r \\cdot \\sin(t) \\\\ r \\cdot \\cos(t) \\end{bmatrix}$$  
Tại điểm $t\_{end}$, ta dựng một hệ trục tọa độ cục bộ (Local Basis) từ vector $\\vec{T}$, $\\vec{N}$ (pháp tuyến) và $\\vec{B}$ (trùng pháp tuyến) \- khung Frenet-Serret \- để vẽ hình nón (Cone) hoặc hình chóp tam giác làm đầu mũi tên sao cho nó quay đúng hướng chuyển động.

#### **3.1.3. Triển Khai Bằng CustomPainter trong Flutter**

Mặc dù đang làm việc trong không gian 3D, nhưng để tối ưu hiệu năng và kiểm soát thẩm mỹ (như độ dày nét vẽ, hiệu ứng glow), việc vẽ mũi tên thường được thực hiện ở lớp phủ 2D (Overlay) thông qua CustomPainter sau khi đã chiếu tọa độ.9

**Quy trình Pipeline Vẽ:**

1. **Sinh điểm mẫu (Sampling):** Chia đường cong tham số $P(t)$ thành $N$ điểm mẫu $P\_{world}\[i\]$.  
2. **Chiếu tọa độ (Projection):** Sử dụng ma trận Camera hiện tại để biến đổi các điểm 3D thành tọa độ màn hình 2D.6  
   $$P\_{screen}\[i\] \= \\text{Viewport} \\times M\_{proj} \\times M\_{view} \\times P\_{world}\[i\]$$  
3. **Vẽ đường dẫn (Path Drawing):** Sử dụng Path.quadraticBezierTo hoặc Path.lineTo để nối các điểm $P\_{screen}$. Điều này giúp tạo ra đường cong mượt mà ngay cả khi số lượng điểm mẫu thấp.15  
4. **Xử lý độ sâu (Fake Depth):** Điều chỉnh độ dày của nét vẽ (strokeWidth) dựa trên giá trị $z$ (độ sâu) của các điểm sau khi biến đổi View Space. Mũi tên ở gần camera sẽ dày hơn, tạo cảm giác phối cảnh giả lập.17

#### **3.1.4. Nguyên Tắc UX Cho Mũi Tên Chỉ Dẫn**

Các nghiên cứu về UX trong môi trường AR/VR chỉ ra rằng 17:

* **Màu sắc:** Cần sử dụng màu sắc có tính ngữ nghĩa (Semiotics). Màu xanh lá cây (Green) cho hướng xoay đúng, màu đỏ (Red) nhấp nháy cho hướng xoay ngược lại (khi sửa lỗi).  
* **Động học (Animation):** Mũi tên không nên tĩnh. Một hoạt ảnh "dòng chảy" (marching ants hoặc gradient flow) dọc theo thân mũi tên giúp người dùng nhận biết chiều chuyển động nhanh hơn 50% so với mũi tên tĩnh.20  
* **Vị trí:** Mũi tên không được che khuất tâm điểm của thao tác. Nó nên nằm "lơ lửng" (hover) ở khoảng cách an toàn (offset) so với bề mặt.

### **3.2. Kỹ Thuật "Ghost Cube" (Khối Bóng Ma)**

Ghost Cube là một kỹ thuật hiển thị nâng cao, trong đó một bản sao bán trong suốt (semi-transparent) của khối Rubik (hoặc các phần quan trọng của nó) được vẽ đè lên hoặc lồng vào khối thực tế để hiển thị trạng thái đích (Target State). Đây là công cụ thiết yếu trong việc dạy các kỹ thuật nâng cao như F2L (First Two Layers), nơi người học cần hình dung vị trí tương lai của một cặp viên (pair).1

#### **3.2.1. Thách Thức Về Render Trong Suốt (Transparency Rendering Issues)**

Trong đồ họa máy tính (OpenGL/Vulkan/Metal), render vật thể trong suốt là một bài toán khó do vấn đề thứ tự vẽ và Z-Buffer.21

* **Z-Writing & Z-Testing:** Vật thể đặc (Opaque) ghi độ sâu vào Z-Buffer để che khuất vật thể phía sau. Vật thể trong suốt không được ghi vào Z-Buffer (để vật thể phía sau vẫn hiện ra) nhưng vẫn phải kiểm tra Z-Buffer (để bị vật thể đặc phía trước che khuất).  
* **Vấn đề:** Nếu vẽ các mặt của Ghost Cube không theo thứ tự từ xa đến gần (Back-to-Front), màu sắc pha trộn (Alpha Blending) sẽ bị sai, dẫn đến các tác vụ giả (artifacts) và mất cảm giác chiều sâu.23

#### **3.2.2. Giải Pháp Kỹ Thuật Render Ghost Cube**

Để hiển thị Ghost Cube chính xác trong Flutter (sử dụng flutter\_cube hoặc OpenGL ES qua FFI), quy trình render phải tuân thủ nghiêm ngặt 25:

1. **Pass 1: Render Khối Thực (Opaque):** Vẽ khối Rubik hiện tại với Z-Write: On, Z-Test: On.  
2. **Pass 2: Sắp xếp Ghost (Sorting):** Tính khoảng cách từ Camera đến tâm của từng mặt (face) của Ghost Cube. Sắp xếp danh sách các mặt cần vẽ theo thứ tự giảm dần của khoảng cách (xa vẽ trước, gần vẽ sau).23  
3. **Pass 3: Render Ghost (Transparent):** Vẽ các mặt Ghost đã sắp xếp với Z-Write: Off, Z-Test: On, và chế độ hòa trộn BlendMode.srcOver (hoặc tương đương: $C\_{out} \= C\_{src} \\cdot \\alpha \+ C\_{dst} \\cdot (1-\\alpha)$).

#### **3.2.3. Thông Số Thiết Kế Cho F2L**

Trong bài học F2L, việc hiển thị toàn bộ Ghost Cube sẽ gây rối mắt (Visual Clutter). Hệ thống chỉ nên hiển thị "Ghost Pair" \- tức là bóng ma của cặp Góc-Cạnh đang được giải.1

* **Opacity (Độ mờ):** Mức độ Alpha lý tưởng nằm trong khoảng **0.3 \- 0.5**.25 Mức này đủ để người dùng nhận diện vị trí đích mà không che khuất các viên thực tế đang di chuyển phía sau.  
* **Visual Cues:** Áp dụng hiệu ứng viền phát sáng (Glow/Outline) cho Ghost Pair để tăng độ nổi bật trên nền các viên khác.19

## ---

**4\. Cơ Chế Phản Hồi Sai Lệch (Error Feedback) và Hiệu Chỉnh Thích Nghi**

Một hệ thống "thông minh" không chỉ hướng dẫn bước đi đúng mà còn phải biết xử lý khi người dùng đi sai. Điều này đòi hỏi một vòng lặp phản hồi khép kín (Closed-loop Feedback System) kết hợp giữa phần cứng IoT và phần mềm thuật toán.

### **4.1. Hệ Thống Nhận Diện Trạng Thái Thời Gian Thực (Real-time State Detection)**

Nền tảng của phản hồi lỗi là khả năng biết chính xác trạng thái vật lý của khối Rubik. Điều này được thực hiện qua kết nối Bluetooth Low Energy (BLE) với Smart Cube (GAN, GoCube).3

#### **4.1.1. Giao Thức Đồng Bộ Hóa (BLE Protocols)**

Hệ thống phải xử lý sự đa dạng và phức tạp của các giao thức phần cứng:

* **GoCube (Giao thức mở):** Sử dụng gói tin định kỳ chứa Checksum để đảm bảo tính toàn vẹn. Dữ liệu bao gồm trạng thái các mặt (Face Mapping) và Quaternion định hướng.3  
* **GAN Cube (Giao thức đóng/Mã hóa):** Sử dụng mã hóa AES-128. Hệ thống cần thực hiện quy trình "Bắt tay" (Handshake) để lấy địa chỉ MAC thực (đặc biệt trên iOS nơi MAC bị ẩn) để sinh khóa giải mã (Key Derivation). Dữ liệu mã hóa cần được giải mã trên luồng riêng (Isolate) để tránh chặn UI.3  
* **Vấn đề MTU (Maximum Transmission Unit):** Gói tin trạng thái đầy đủ thường lớn hơn giới hạn 23 bytes mặc định của BLE 4.0. Hệ thống phải chủ động đàm phán MTU lên 512 bytes (trên Android) hoặc lắng nghe sự kiện thay đổi MTU (trên iOS) để tránh phân mảnh dữ liệu (Fragmentation), nguyên nhân chính gây mất mát thông tin trạng thái.3

#### **4.1.2. Xử Lý Sai Số Cảm Biến (Drift Correction)**

Cảm biến con quay hồi chuyển (IMU) luôn có sai số tích lũy theo thời gian (Drift), khiến hướng của khối ảo trên màn hình lệch dần so với khối thật.3

* **Chuẩn hóa Quaternion:** Dữ liệu thô từ cảm biến thường bị nhiễu. Hệ thống phải chuẩn hóa vector Quaternion ($x, y, z, w$) về độ lớn đơn vị ($Magnitude \= 1$) trước khi sử dụng để tránh biến dạng hình học.3  
  $$\\text{normalize}(q) \= \\frac{q}{\\sqrt{x^2+y^2+z^2+w^2}}$$  
* Cơ chế Reset Orientation: Hệ thống duy trì một Quaternion bù ($Q\_{offset}$). Khi người dùng thực hiện thao tác "Reset" (hoặc hệ thống tự động phát hiện khối đang nằm yên trên mặt phẳng), $Q\_{offset}$ được cập nhật. Trạng thái hiển thị $Q\_{display}$ luôn được tính toán lại:

  $$Q\_{display} \= Q\_{offset}^{-1} \\times Q\_{ble\\\_input}$$

### **4.2. Logic Phản Hồi và Hiệu Chỉnh Thích Nghi (Adaptive Correction)**

Khi hệ thống phát hiện trạng thái thực tế ($S\_{act}$) khác với trạng thái mong đợi ($S\_{exp}$) của bài học, nó kích hoạt quy trình xử lý lỗi thích nghi.1

#### **4.2.1. Phân Loại Lỗi (Error Classification)**

Dựa trên Logic Sư phạm (Pedagogical Logic), lỗi được phân thành 3 loại:

1. **Lỗi Nhỏ (Slip/Recoverable):** Người dùng xoay nhầm chiều (U thay vì U').  
   * *Phản hồi:* Hiển thị ngay lập tức mũi tên 3D màu đỏ chỉ hướng xoay ngược lại. Không thay đổi ngữ cảnh bài học.  
2. **Lỗi Nhánh (Branching Error):** Người dùng vô tình thực hiện một bước đi hợp lệ nhưng dẫn đến một trường hợp khác (ví dụ: Trong F2L, vô tình ghép được một cặp khác).  
   * *Phản hồi:* Hệ thống nhận diện cơ hội giáo dục mới. Thay vì báo sai, hệ thống *chuyển hướng* (Reroute) bài học sang giải cặp viên mới đó. Đây là tính năng "Adaptive Learning" cao cấp, giữ cho dòng chảy (Flow) của người học không bị ngắt quãng.1  
3. **Lỗi Kẹt (Dead-end/Edge Case):** Người dùng đưa khối vào trạng thái khó xử lý (ví dụ: viên cạnh bị lật mặt ngay tại chỗ trong tầng 2).  
   * *Phản hồi:* Hệ thống kích hoạt quy trình "Giải cứu". Nó hướng dẫn một thuật toán phụ (như "Righty Alg" ngẫu nhiên) để đẩy viên bị kẹt ra khỏi khe, đưa về trạng thái cơ bản để tiếp tục bài học.1

#### **4.2.2. Thuật Toán Tìm Kiếm Đường Đi Mới (Re-pathing Algorithm)**

Để thực hiện hiệu chỉnh thích nghi, ứng dụng không thể chỉ dựa vào các kịch bản cứng nhắc. Nó cần khả năng tự động giải toán thời gian thực.

* **Core Engine (C++):** Sử dụng thư viện **min2phase** hoặc **Kociemba** chạy qua Dart FFI.2 Khi có lỗi, hệ thống gửi trạng thái sai $S\_{act}$ vào Engine.  
* **Bộ lọc Sư phạm:** Engine tìm ra lời giải ngắn nhất về đích. Tuy nhiên, lời giải này thường quá tối ưu và khó hiểu (20 bước loạn xạ). Một lớp bộ lọc (Pedagogical Filter) sẽ so sánh lời giải này với các mẫu (patterns) LBL/CFOP để chọn ra đường đi *dễ hiểu nhất* chứ không phải ngắn nhất, đảm bảo tính nhất quán của phương pháp dạy.1

## ---

**5\. Kiến Trúc Hệ Thống và Đề Xuất Công Nghệ**

Để hiện thực hóa các phân tích trên thành một sản phẩm thương mại mượt mà, chúng tôi đề xuất kiến trúc hệ thống lai (Hybrid Architecture) tối ưu cho Flutter.

### **5.1. Tech Stack (Ngăn Xếp Công Nghệ)**

| Phân Hệ | Công Nghệ Đề Xuất | Lý Do Kỹ Thuật |
| :---- | :---- | :---- |
| **Giao diện & 3D** | **Native Widget-Based (Pseudo-3D)** kết hợp CustomPainter | Phương pháp giả lập 3D bằng Transform widget nhẹ hơn engine 3D thật, cho phép tùy biến UI cực cao trên từng mặt cubie và tích hợp Raycasting qua HitTestBehavior dễ dàng.9 |
| **Tính Toán Logic** | **C++ (min2phase)** qua **Dart FFI** | Đảm bảo tốc độ tìm kiếm lời giải thích nghi \< 50ms. Xử lý nặng về Bitboard cho Pattern Matching trong F2L/OLL.27 |
| **Kết Nối IoT** | flutter\_blue\_plus \+ Custom Driver (Strategy Pattern) | Quản lý kết nối BLE đa luồng, xử lý MTU fragmentation và giải mã AES-128 hiệu năng cao.3 |
| **Đồng Bộ Dữ Liệu** | **Flutter Isolates** \+ **Riverpod** | Đẩy toàn bộ việc giải mã BLE và tính toán Quaternion sang Isolate để đảm bảo UI luôn đạt 60fps. Riverpod quản lý luồng dữ liệu (Stream) phản ứng.2 |

### **5.2. Biểu Đồ Luồng Dữ Liệu (Data Flow)**

1. **Sensor Input:** BLE Stream (60Hz) $\\rightarrow$ Background Isolate.  
2. **Processing:**  
   * Isolate: Giải mã AES $\\rightarrow$ Kiểm tra Checksum $\\rightarrow$ Chuẩn hóa Quaternion $\\rightarrow$ Mapping mặt xoay.  
   * Result: Gửi trạng thái sạch (State Object) về Main Thread.  
3. **Application Logic:**  
   * State Manager (Riverpod): Cập nhật mô hình dữ liệu.  
   * Pedagogical Engine: So sánh $S\_{act}$ vs $S\_{exp}$.  
     * Sai $\\rightarrow$ Gọi C++ Solver $\\rightarrow$ Tạo hướng dẫn sửa lỗi.  
     * Đúng $\\rightarrow$ Chuyển sang bước tiếp theo trong cây FSM.  
4. **Presentation:**  
   * Render Engine: Cập nhật góc xoay khối Rubik (Quaternion).  
   * Overlay System: Tính toán lại tọa độ mũi tên 3D (Projection) $\\rightarrow$ Vẽ lại Canvas.9

## ---

**6\. Kết Luận và Kiến Nghị Triển Khai**

Việc xây dựng một hệ thống giảng dạy Rubik tương tác 3D không chỉ đơn thuần là bài toán hiển thị đồ họa, mà là sự tổng hòa tinh tế giữa **Toán học không gian**, **Kỹ thuật hệ thống thời gian thực**, và **Tâm lý học sư phạm**.

Báo cáo đã xác định các yếu tố then chốt cho sự thành công:

1. **Raycasting chính xác:** Phân biệt rạch ròi giữa quan sát và thao tác là nền tảng của trải nghiệm người dùng tự nhiên.  
2. **Trực quan hóa thông minh:** Mũi tên tham số hóa và Ghost Cube với kỹ thuật render trong suốt đúng đắn giúp giảm tải gánh nặng nhận thức, biến các công thức trừu tượng thành trực giác hình học.  
3. **Phản hồi thích nghi:** Hệ thống phải "bao dung" với lỗi của người dùng, sử dụng sức mạnh tính toán để biến mỗi sai lầm thành một cơ hội học tập (Adaptive Learning) thay vì chỉ báo lỗi cứng nhắc.

**Kiến nghị:** Đội ngũ phát triển cần ưu tiên xây dựng tầng Core Engine bằng C++ và cơ chế giao tiếp qua Isolate ngay từ đầu. Việc xử lý đồng bộ BLE và giải thuật tìm đường là nút thắt cổ chai lớn nhất về hiệu năng. Đồng thời, cần đầu tư vào việc tinh chỉnh các tham số đồ họa (độ dày mũi tên, độ mờ Ghost Cube) thông qua kiểm thử người dùng (A/B Testing) để tìm ra "điểm ngọt" (sweet spot) cho trải nghiệm học tập tốt nhất.

## ---

**7\. Tài Liệu Tham Khảo Chính (Tích Hợp Trong Bài)**

* 1: Nghiên cứu Thuật toán Sư phạm Giải Rubik.  
* 2: Lộ Trình Phát Triển Ứng Dụng Rubik.  
* 3: Nghiên cứu Giao thức Smart Cube & Bảo mật.  
* 27: Tối ưu Thuật toán Giải bằng C++.  
* 9: Báo cáo Nghiên cứu Mô phỏng 3D Rubik.  
* : Các nguồn tài liệu bổ trợ chuyên sâu về Raycasting, Parametric Equations, và Graphics Rendering (OpenGL/Flutter).

#### **Works cited**

1. Nghiên cứu Thuật toán Sư phạm Giải Rubik  
2. Lộ Trình Phát Triển Ứng Dụng Rubik  
3. Nghiên cứu Giao thức Smart Cube & Bảo mật  
4. Raycasting | Documentation \- Roblox Creator Hub, accessed on January 9, 2026, [https://create.roblox.com/docs/workspace/raycasting](https://create.roblox.com/docs/workspace/raycasting)  
5. Ray casting \- Wikipedia, accessed on January 9, 2026, [https://en.wikipedia.org/wiki/Ray\_casting](https://en.wikipedia.org/wiki/Ray_casting)  
6. Physics \- Raycasting, accessed on January 9, 2026, [https://research.ncl.ac.uk/game/mastersdegree/gametechnologies/physicstutorials/1raycasting/Physics%20-%20Raycasting.pdf](https://research.ncl.ac.uk/game/mastersdegree/gametechnologies/physicstutorials/1raycasting/Physics%20-%20Raycasting.pdf)  
7. Raycasting object "detection" : r/opengl \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/opengl/comments/7qqbzf/raycasting\_object\_detection/](https://www.reddit.com/r/opengl/comments/7qqbzf/raycasting_object_detection/)  
8. How to pick a 3D object using raycasting in C++ | by LoganDev | Medium, accessed on January 9, 2026, [https://medium.com/@logandvllrd/how-to-pick-a-3d-object-using-raycasting-in-c-39112aed1987](https://medium.com/@logandvllrd/how-to-pick-a-3d-object-using-raycasting-in-c-39112aed1987)  
9. Báo cáo Nghiên cứu Mô phỏng 3D Rubik  
10. How to detect clicks (touch) on specific parts of 3d model? \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/42263342/how-to-detect-clicks-touch-on-specific-parts-of-3d-model](https://stackoverflow.com/questions/42263342/how-to-detect-clicks-touch-on-specific-parts-of-3d-model)  
11. Using GestureDetector for Custom Touch Interactions in Flutter \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/using-gesturedetector-for-custom-touch-interactions-in-flutter](https://vibe-studio.ai/insights/using-gesturedetector-for-custom-touch-interactions-in-flutter)  
12. ParametricPlot3D: Plot 3D parametric curves or surfaces—Wolfram Documentation, accessed on January 9, 2026, [https://reference.wolfram.com/language/ref/ParametricPlot3D.html](https://reference.wolfram.com/language/ref/ParametricPlot3D.html)  
13. 10.1/13.1 Parametric Curves Intro (2D and 3D) Parametric equations: x \= x(t), y \= y(t), z \= z(t) To plot, you select various va, accessed on January 9, 2026, [https://www.math.washington.edu/\~aloveles/Math126Winter2016/10-1%20and%2013-1%20Overheads%20(Landscape).pdf](https://www.math.washington.edu/~aloveles/Math126Winter2016/10-1%20and%2013-1%20Overheads%20\(Landscape\).pdf)  
14. Why does my transparent material have z-fighting? : r/Unity3D \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/Unity3D/comments/17av7th/why\_does\_my\_transparent\_material\_have\_zfighting/](https://www.reddit.com/r/Unity3D/comments/17av7th/why_does_my_transparent_material_have_zfighting/)  
15. Flutter custompaint basics: Drawing lines and curve part 2 | QuadraticBezierCurve, accessed on January 9, 2026, [https://www.youtube.com/watch?v=qv4Nl0KatWg](https://www.youtube.com/watch?v=qv4Nl0KatWg)  
16. Making a Curve Arrow through Custom Painting in Flutter | by Sanskar Gupta | Medium, accessed on January 9, 2026, [https://medium.com/@sanskarg.cm.18/making-a-curve-arrow-through-custom-painting-in-flutter-3cb28d230fb3](https://medium.com/@sanskarg.cm.18/making-a-curve-arrow-through-custom-painting-in-flutter-3cb28d230fb3)  
17. A Guide to Designing with Arrows | Shutterstock, accessed on January 9, 2026, [https://www.shutterstock.com/blog/arrows-in-graphic-design](https://www.shutterstock.com/blog/arrows-in-graphic-design)  
18. Visualizing direction and the use of arrows | by Joseph Mackereth \- UX Collective, accessed on January 9, 2026, [https://uxdesign.cc/visualizing-direction-and-the-use-of-arrows-4b65126d0677](https://uxdesign.cc/visualizing-direction-and-the-use-of-arrows-4b65126d0677)  
19. Arrow, Bézier Curve, or Halos? – Comparing 3D Out-of-View Object Visualization Techniques for Handheld Augmented Reality \- ResearchGate, accessed on January 9, 2026, [https://www.researchgate.net/publication/366625722\_Arrow\_Bezier\_Curve\_or\_Halos\_-\_Comparing\_3D\_Out-of-View\_Object\_Visualization\_Techniques\_for\_Handheld\_Augmented\_Reality](https://www.researchgate.net/publication/366625722_Arrow_Bezier_Curve_or_Halos_-_Comparing_3D_Out-of-View_Object_Visualization_Techniques_for_Handheld_Augmented_Reality)  
20. 6 Animation Guidelines for UX Design | by José Torre \- Prototypr, accessed on January 9, 2026, [https://blog.prototypr.io/6-animation-guidelines-for-ux-design-74c90eb5e47a](https://blog.prototypr.io/6-animation-guidelines-for-ux-design-74c90eb5e47a)  
21. Would like advice on back-to-front rendering of transparent cubes : r/opengl \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/opengl/comments/1nujskd/would\_like\_advice\_on\_backtofront\_rendering\_of/](https://www.reddit.com/r/opengl/comments/1nujskd/would_like_advice_on_backtofront_rendering_of/)  
22. Transparency and sorting in Unity | Jakob Svane Knudsen \- WordPress.com, accessed on January 9, 2026, [https://jakobknudsen.wordpress.com/2013/07/20/transparency-and-sorting/](https://jakobknudsen.wordpress.com/2013/07/20/transparency-and-sorting/)  
23. Order of translucent object rendering \- opengl \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/46573366/order-of-translucent-object-rendering](https://stackoverflow.com/questions/46573366/order-of-translucent-object-rendering)  
24. opengl z-sorting transparency \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/5984887/opengl-z-sorting-transparency](https://stackoverflow.com/questions/5984887/opengl-z-sorting-transparency)  
25. Transparent 3d models and texture value accumulation \- Scripting Issues \- Panda3D, accessed on January 9, 2026, [https://discourse.panda3d.org/t/transparent-3d-models-and-texture-value-accumulation/5326](https://discourse.panda3d.org/t/transparent-3d-models-and-texture-value-accumulation/5326)  
26. WebGL rendering transparent objects. Render order \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/17523958/webgl-rendering-transparent-objects-render-order](https://stackoverflow.com/questions/17523958/webgl-rendering-transparent-objects-render-order)  
27. Tối ưu Thuật toán Giải bằng C++