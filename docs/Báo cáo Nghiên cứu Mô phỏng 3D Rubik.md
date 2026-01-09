# **Báo Cáo Nghiên Cứu Kỹ Thuật Chuyên Sâu: Kiến Trúc 3D Rendering Core và Hệ Thống Tương Tác Nâng Cao Cho Ứng Dụng Mô Phỏng Rubik Trên Nền Tảng Flutter**

## **1\. Tổng Quan Điều Hành và Định Nghĩa Phạm Vi Kỹ Thuật**

### **1.1. Bối Cảnh và Thách Thức Kỹ Thuật**

Sự phát triển của các ứng dụng mô phỏng khối Rubik (Magic Cube) trên thiết bị di động đòi hỏi sự cân bằng tinh tế giữa độ chính xác toán học của các thuật toán giải (solver algorithms) và hiệu năng hiển thị đồ họa thời gian thực (real-time rendering). Trong khi các engine game chuyên dụng như Unity hay Unreal cung cấp sẵn các công cụ mạnh mẽ để xử lý không gian 3D, việc lựa chọn Flutter—một framework UI tập trung vào 2D—đặt ra những thách thức kiến trúc độc đáo. Yêu cầu đặt ra không chỉ là hiển thị một mô hình tĩnh, mà là xây dựng một "3D Rendering Core" có khả năng xử lý tương tác vật lý phức tạp: xoay nhóm các khối con (sub-objects/cubies) độc lập, đồng bộ hóa trạng thái logic với trạng thái hiển thị, và vẽ các lớp phủ hướng dẫn (overlay) chính xác trong không gian phối cảnh.

Báo cáo này tập trung vào việc giải quyết bài toán cốt lõi: Làm thế nào để xây dựng một hệ thống mô phỏng Rubik đạt chuẩn thương mại (60-120 FPS) trên Flutter? Chúng tôi sẽ đi sâu vào phân tích so sánh giữa hai trường phái kỹ thuật chính: sử dụng thư viện render đối tượng 3D truyền thống (flutter\_cube) và phương pháp tự xây dựng hệ thống giả lập 3D dựa trên Widget (Native Widget-Based/Pseudo-3D). Đồng thời, báo cáo sẽ giải mã chi tiết các thuật toán đại số tuyến tính cần thiết cho việc thao tác ma trận (Matrix Transformation) để xoay các mặt khối, cũng như quy trình pipeline đồ họa để ánh xạ tọa độ không gian 3D sang màn hình 2D phục vụ cho việc vẽ mũi tên hướng dẫn.1

### **1.2. Mục Tiêu Nghiên Cứu**

Nghiên cứu này nhằm mục đích cung cấp một tài liệu kỹ thuật toàn diện cho các kiến trúc sư phần mềm và lập trình viên cao cấp, bao gồm:

1. **Đánh giá Kiến trúc Rendering:** So sánh sâu sắc giữa flutter\_cube và Native Widget-Based về hiệu năng, khả năng mở rộng và độ phức tạp triển khai.  
2. **Giải Mã Logic Xoay (Rotation Logic):** Phân tích thuật toán nhóm 9 khối con sử dụng Ma trận biến đổi (Matrix4) và Quaternions để tránh hiện tượng khóa trục (Gimbal Lock).  
3. **Hệ Thống Lớp Phủ (Overlay System):** Xây dựng pipeline toán học để chiếu (project) các điểm 3D lên mặt phẳng 2D, cho phép vẽ các chỉ dẫn đồ họa (mũi tên, vùng sáng) bám sát vào bề mặt khối Rubik đang chuyển động.  
4. **Tối Ưu Hóa Hiệu Năng:** Đề xuất các chiến lược tối ưu hóa bộ nhớ và GPU, bao gồm việc sử dụng Dart FFI cho các tác vụ tính toán nặng.

## **2\. Cơ Sở Lý Thuyết: Toán Học 3D Trong Môi Trường Flutter**

Trước khi đi sâu vào các giải pháp cụ thể, cần thiết lập nền tảng toán học mà cả hai phương pháp đều dựa vào. Trong Flutter, thư viện vector\_math đóng vai trò là xương sống cho mọi tính toán không gian.

### **2.1. Ma Trận Biến Đổi (Transformation Matrix \- Matrix4)**

Mọi đối tượng trong không gian 3D được định vị và biến đổi thông qua ma trận 4x4. Trong Flutter, lớp Matrix4 lưu trữ dữ liệu dưới dạng mảng 16 phần tử kiểu Float64List theo thứ tự cột trước (column-major).2 Một ma trận biến đổi tổng hợp $M$ thường là kết quả của phép nhân:

$$M \= M\_{translation} \\times M\_{rotation} \\times M\_{scale}$$

Trong đó:

* $M\_{translation}$: Ma trận tịnh tiến, di chuyển đối tượng đến vị trí $(x, y, z)$.  
* $M\_{rotation}$: Ma trận quay, thường được cấu thành từ các phép quay quanh trục Euler ($R\_x, R\_y, R\_z$) hoặc từ Quaternion.  
* $M\_{scale}$: Ma trận tỷ lệ.

Đối với khối Rubik, phép biến đổi quan trọng nhất là phép quay quanh một điểm neo (pivot point). Tuy nhiên, Matrix4 mặc định thực hiện các phép biến đổi quanh gốc tọa độ $(0,0,0)$. Do đó, để xoay một mặt của khối Rubik quanh tâm của khối (chứ không phải tâm của từng cubie), ta phải thực hiện chuỗi biến đổi: Tịnh tiến về gốc \-\> Xoay \-\> Tịnh tiến ngược lại vị trí cũ.4

### **2.2. Hệ Tọa Độ và Pipeline Chiếu (Projection Pipeline)**

Để hiển thị một vật thể 3D lên màn hình 2D, các đỉnh (vertices) của vật thể phải đi qua một pipeline chuyển đổi tọa độ nghiêm ngặt 6:

1. **Local Space (Không gian cục bộ):** Tọa độ của các đỉnh so với tâm của chính khối cubie đó.  
2. **World Space (Không gian thế giới):** Tọa độ của cubie trong toàn bộ khối Rubik, đạt được bằng cách nhân với *Model Matrix*.  
3. **View Space (Không gian nhìn/Camera):** Tọa độ so với camera, đạt được bằng cách nhân với *View Matrix* (thường là nghịch đảo của ma trận vị trí camera).  
4. **Clip Space (Không gian cắt):** Tọa độ sau khi áp dụng phép chiếu phối cảnh (Perspective Projection), nơi các vật thể ở xa được thu nhỏ lại. Trong Flutter, điều này thường được thực hiện thủ công bằng cách gán giá trị cho phần tử entry(3, 2\) của ma trận, tương ứng với hệ số $1/d$ (nghịch đảo khoảng cách hội tụ).5  
5. **Screen Space (Không gian màn hình):** Tọa độ pixel cuối cùng trên thiết bị (Viewport transform).

Hiểu rõ pipeline này là điều kiện tiên quyết để thực hiện yêu cầu vẽ lớp phủ mũi tên hướng dẫn (sẽ được phân tích chi tiết ở Mục 6).

## **3\. Phân Tích Phương Pháp 1: Sử Dụng Thư Viện flutter\_cube**

### **3.1. Kiến Trúc Hướng Đối Tượng (Object-Oriented Architecture)**

flutter\_cube là một thư viện render 3D thuần Dart, hoạt động dựa trên việc phân tích (parsing) định dạng tệp Wavefront OBJ. Kiến trúc của nó được xây dựng quanh các khái niệm đồ họa cổ điển 1:

* **Scene:** Không gian chứa toàn bộ các đối tượng, camera và ánh sáng.  
* **Object:** Đơn vị cơ bản, có thể chứa lưới (Mesh) để vẽ hoặc đóng vai trò là cha (Parent) của các đối tượng khác.  
* **Mesh:** Tập hợp các đỉnh, pháp tuyến (normals) và tọa độ texture (UVs).

Trong mô hình này, khối Rubik không phải là một thực thể đơn lẻ mà là một tổ hợp của 27 Object (26 khối con và 1 tâm trục vô hình). Mỗi Object quản lý ma trận biến đổi cục bộ của riêng nó.

### **3.2. Cơ Chế Xoay Nhóm (Grouping/Parenting)**

Thách thức lớn nhất khi sử dụng flutter\_cube cho Rubik là việc xoay một mặt (9 khối con). Các engine 3D thường giải quyết việc này bằng cơ chế "Parenting" động.10  
Quy trình thực hiện như sau:

1. **Xác định nhóm:** Khi người dùng ra lệnh xoay mặt Phải (R), hệ thống duyệt qua danh sách 26 khối con, lọc ra các khối có tọa độ $x \> 0$ (giả sử tâm khối là 0).  
2. **Tạo Pivot:** Tạo một Object rỗng (Dummy Node) tại tâm khối Rubik $(0,0,0)$.  
3. **Gắn kết (Attach):** Tạm thời gán 9 khối con này làm con (children) của Pivot Object. Điều quan trọng là phải giữ nguyên vị trí tuyệt đối (World Position) của chúng khi thay đổi cha. Điều này đòi hỏi phép nhân ma trận nghịch đảo của cha mới.11  
4. **Thực hiện xoay:** Áp dụng phép quay (ví dụ 90 độ quanh trục X) lên Pivot Object. Nhờ tính chất phân cấp của Scene Graph, tất cả 9 khối con sẽ xoay theo quỹ đạo tròn quanh tâm.  
5. **Tách rời (Detach):** Sau khi hoàn tất hoạt ảnh, tách 9 khối con ra khỏi Pivot và cập nhật lại ma trận biến đổi của chúng để chúng trở lại là các đối tượng độc lập trong World Space.

### **3.3. Hạn Chế Kỹ Thuật và Hiệu Năng**

Mặc dù flutter\_cube cung cấp một mô hình tư duy trực quan (tương tự Unity), nó bộc lộ nhiều điểm yếu trên Flutter:

* **Render CPU:** flutter\_cube sử dụng Canvas của Flutter để vẽ các tam giác. Trên các thiết bị di động, việc rasterize hàng nghìn tam giác mỗi khung hình (60 lần/giây) bằng CPU là một gánh nặng lớn, dẫn đến hiện tượng sụt giảm FPS và nóng máy.1  
* **Thiếu Z-Sorting chính xác:** Dù có Z-buffer cơ bản, việc xử lý minh bạch (transparency) hoặc các giao điểm phức tạp giữa các mặt phẳng thường gặp lỗi hiển thị (glitch) do hạn chế của thuật toán sắp xếp độ sâu đơn giản.12  
* **Khả năng tùy biến thấp:** Việc thêm các hiệu ứng đặc biệt như "glow" cho cubie đang được chọn hoặc vẽ mũi tên cong 3D lên bề mặt là cực kỳ khó khăn vì phải can thiệp vào shader hoặc logic vẽ thấp cấp của thư viện.1

## **4\. Phân Tích Phương Pháp 2: Native Widget-Based (Pseudo-3D)**

### **4.1. Triết Lý "Everything is a Widget"**

Phương pháp Native Widget-Based (hay Pseudo-3D) từ chối việc sử dụng các mô hình 3D truyền thống (OBJ/GLB). Thay vào đó, nó tận dụng sức mạnh của widget Transform kết hợp với Stack để "đánh lừa" thị giác.1  
Mỗi mặt của một cubie (sticker) được đại diện bởi một Container (hoặc Image) widget. Một khối Rubik 3x3 bao gồm 54 mặt sticker (9 mặt/bên x 6 bên).  
Hệ thống không render các khối lập phương đặc; nó chỉ render các mặt phẳng (2D Planes) được sắp xếp trong không gian 3D rỗng.

### **4.2. Kỹ Thuật "Pseudo-3D" Với Transform và Matrix4**

Để tạo ra ảo giác 3D từ các widget 2D, ta sử dụng thuộc tính transform của widget Container.  
Một sticker ở mặt Trước (Front) sẽ được khởi tạo với ma trận:

Dart

Matrix4.identity()..translate(0.0, 0.0, size/2)

Một sticker ở mặt Phải (Right) sẽ là:

Dart

Matrix4.identity()  
 ..rotateY(pi / 2)  
 ..translate(0.0, 0.0, size/2)

Điểm mấu chốt để tạo ra chiều sâu là áp dụng một phép biến đổi phối cảnh lên widget cha chứa toàn bộ khối Rubik:

Dart

Transform(  
  transform: Matrix4.identity()..setEntry(3, 2, 0.001), // Hệ số phối cảnh  
  child: CubeStack(...)  
)

Giá trị 0.001 tại entry(3,2) kích hoạt phép chia cho $z$ trong pipeline rendering của Skia, khiến các widget ở xa tâm màn hình hiển thị nhỏ hơn.5

### **4.3. Thuật Toán Z-Sorting (Sắp Xếp Độ Sâu Thủ Công)**

Khác với flutter\_cube nơi Z-buffer được xử lý tự động (dù hạn chế), phương pháp Widget-based yêu cầu lập trình viên tự quản lý thứ tự vẽ. Trong Stack, widget nào nằm cuối danh sách children sẽ đè lên các widget trước đó. Khi khối Rubik xoay, các mặt phía sau (có tọa độ Z nhỏ hơn hoặc lớn hơn tùy hệ trục) phải được vẽ trước.12

Thuật toán Z-sorting cần thực hiện tại mỗi khung hình (frame) của animation:

1. **Tính toán vị trí:** Với mỗi sticker (widget), nhân vị trí gốc của nó với ma trận xoay hiện tại của toàn bộ khối Rubik để lấy tọa độ thế giới thực $(x\_w, y\_w, z\_w)$.  
2. **Sắp xếp:** Sắp xếp danh sách 54 widget dựa trên giá trị $z\_w$. Các widget có $z\_w$ xa camera nhất sẽ được đưa lên đầu danh sách (vẽ trước).  
3. **Rebuild:** Cập nhật lại danh sách children của Stack.

Mặc dù nghe có vẻ tốn kém, nhưng việc sắp xếp 54 phần tử là cực kỳ nhanh (vài micro giây) so với việc rasterize mô hình 3D. Đây là lý do phương pháp này đạt hiệu năng rất cao.1

## **5\. So Sánh Đối Chiếu và Kiến Nghị Lựa Chọn**

| Tiêu Chí | flutter\_cube (OBJ/Dart) | Native Widget-Based (Pseudo-3D) |
| :---- | :---- | :---- |
| **Bản chất** | Engine 3D mini, dựa trên Mesh & Vertices | Giả lập 3D bằng 2D Planar Widgets |
| **Hiệu năng** | Phụ thuộc CPU/Software Render. Khó đạt 60FPS ổn định trên máy yếu. | Tận dụng Skia/Impeller (GPU accelerated). Rất nhẹ, 60-120 FPS. |
| **Độ chân thực** | Cao. Hỗ trợ ánh sáng, bóng đổ, texture phức tạp. | Thấp/Trung bình. Chỉ là các mặt phẳng màu/ảnh. Khó làm ánh sáng động. |
| **Tương tác** | Phức tạp. Cần Raycasting để xác định điểm chạm trên Mesh. | Rất dễ. Dùng GestureDetector trực tiếp trên từng Widget sticker. |
| **Xoay Nhóm** | Cần cơ chế Parenting/Grouping phức tạp trong Scene Graph. | Tính toán Matrix4 thuần túy. Linh hoạt nhưng nặng về toán học. |
| **Tùy biến UI** | Khó. Phải sửa texture map của model 3D. | Rất dễ. Sticker có thể là bất kỳ Widget nào (Text, Icon, Animation). |

**Kiến nghị:** Đối với một ứng dụng Rubik hiện đại chú trọng vào **trải nghiệm người dùng mượt mà**, **tốc độ giải đố** và **tính năng hướng dẫn**, phương pháp **Native Widget-Based** là lựa chọn tối ưu hơn. Sự hy sinh về độ chân thực của ánh sáng (lighting) được đền bù xứng đáng bằng độ phản hồi tức thì và khả năng tùy biến vô hạn của hệ thống Widget.

## **6\. Kỹ Thuật Chuyên Sâu: Xoay Nhóm 9 Khối Con Bằng Ma Trận**

Trong phương pháp Native Widget-Based, "khối con" (cubie) thực chất là một trạng thái logic quản lý một nhóm các widget sticker. Để xoay một mặt, ta không thực sự gắn chúng vào một cha (parent) như trong engine 3D, mà ta biến đổi ma trận của chính chúng.

### **6.1. Định Danh và Lựa Chọn (Selection Algorithm)**

Mỗi cubie được định danh bởi tọa độ nguyên $(x, y, z)$ trong hệ trục rời rạc $\\{-1, 0, 1\\}^3$.

* Mặt Phải (R): Tất cả cubie có $x \= 1$.  
* Mặt Trái (L): Tất cả cubie có $x \= \-1$.  
* Mặt Trên (U): Tất cả cubie có $y \= \-1$ (lưu ý hệ trục Y của Flutter hướng xuống, nên trên là âm).

Khi nhận lệnh xoay mặt R, thuật toán sẽ lọc danh sách cubie:

Dart

var targets \= cubies.where((c) \=\> c.x \== 1).toList();

.14

### **6.2. Toán Học Của Phép Xoay (Rotation Math)**

Để tạo hoạt ảnh xoay mượt mà, ta sử dụng một giá trị angle biến thiên từ $0$ đến $\\pi/2$ (90 độ).  
Tại mỗi frame, ma trận biến đổi hiển thị ($M\_{display}$) của một cubie đang xoay được tính như sau:

$$M\_{display} \= M\_{group\\\_rotation} \\times M\_{current\\\_state}$$

Trong đó $M\_{group\\\_rotation}$ là ma trận quay quanh trục đi qua tâm khối Rubik. Ví dụ, xoay quanh trục X:

$$M\_{rotX}(\\theta) \= \\begin{bmatrix} 1 & 0 & 0 & 0 \\\\ 0 & \\cos\\theta & \-\\sin\\theta & 0 \\\\ 0 & \\sin\\theta & \\cos\\theta & 0 \\\\ 0 & 0 & 0 & 1 \\end{bmatrix}$$

Điều quan trọng là phép nhân này phải thực hiện trong không gian thế giới (World Space). Trong Matrix4 của Dart, điều này thường tương ứng với việc nhân phía trước (pre-multiply) hoặc sử dụng các hàm như rotateX lên một ma trận đơn vị rồi nhân với ma trận vị trí.2

### **6.3. Vấn Đề Re-indexing (Cập Nhật Trạng Thái Logic)**

Sau khi hoạt ảnh xoay kết thúc (góc quay đạt 90 độ), vị trí vật lý của cubie đã thay đổi, nhưng tọa độ logic $(x, y, z)$ trong bộ nhớ vẫn giữ nguyên nếu không cập nhật. Điều này sẽ dẫn đến việc lần xoay tiếp theo sẽ chọn sai khối.  
Hệ thống cần áp dụng một phép biến đổi tọa độ số nguyên. Ví dụ, xoay 90 độ quanh trục Z theo chiều kim đồng hồ:

* $x\_{new} \= \-y\_{old}$  
* $y\_{new} \= x\_{old}$  
* $z\_{new} \= z\_{old}$

Đồng thời, ma trận biến đổi ($M\_{current\\\_state}$) của cubie phải được cập nhật vĩnh viễn (lũy kế) với ma trận xoay 90 độ vừa thực hiện, và angle của animation được reset về 0\. Việc này đảm bảo tính liên tục của trạng thái khối.14

## **7\. Kỹ Thuật Vẽ Lớp Phủ Mũi Tên Hướng Dẫn (Overlay Arrow System)**

Một tính năng nâng cao là vẽ các mũi tên hướng dẫn (ví dụ: mũi tên cong chỉ chiều xoay U') đè lên khối 3D. Để làm điều này một cách thuyết phục, mũi tên 2D phải "bám dính" vào bề mặt 3D khi người dùng xoay camera hoặc xoay khối.

### **7.1. Pipeline Chuyển Đổi Tọa Độ (World-to-Screen Projection)**

Để vẽ mũi tên, ta cần biết tọa độ màn hình $(x\_s, y\_s)$ của các điểm mốc trên khối Rubik (ví dụ: tâm của mặt U). Quy trình chuyển đổi sử dụng vector\_math như sau 17:

1. **Xác định điểm 3D ($P\_{world}$):** Lấy tọa độ trung tâm của mặt cần vẽ trong không gian thế giới.  
2. **Biến đổi Camera ($M\_{view}$):** Nếu sử dụng InteractiveViewer hoặc tự xoay toàn bộ khối Stack, ta có một ma trận view tổng thể.  
3. **Biến đổi Phối Cảnh ($M\_{proj}$):** Sử dụng ma trận phối cảnh đã gán cho Transform (với setEntry(3, 2, 0.001)).  
4. Tính toán:

   $$P\_{clip} \= M\_{proj} \\times M\_{view} \\times P\_{world}$$

   Chuẩn hóa tọa độ thiết bị (NDC):

   $$P\_{ndc}.x \= P\_{clip}.x / P\_{clip}.w$$  
   $$P\_{ndc}.y \= P\_{clip}.y / P\_{clip}.w$$  
5. Viewport Transform: Chuyển từ NDC $\[-1, 1\]$ sang tọa độ pixel màn hình:

   $$x\_{screen} \= (P\_{ndc}.x \+ 1\) / 2 \\times \\text{screenWidth}$$  
   $$y\_{screen} \= (1 \- P\_{ndc}.y) / 2 \\times \\text{screenHeight}$$

### **7.2. Vẽ Mũi Tên Cong Bằng CustomPainter**

Sau khi có được các điểm đầu, điểm cuối và điểm điều khiển (control points) trong tọa độ màn hình, ta sử dụng CustomPainter để vẽ.19

* **Path:** Sử dụng Path.quadraticBezierTo để tạo đường cong mềm mại cho mũi tên xoay.  
* **Arrow Head:** Tính toán góc tiếp tuyến tại điểm cuối của đường cong để vẽ đầu mũi tên hướng đúng chiều xoay.20  
* **Z-Ordering cho Overlay:** Để mũi tên trông như đang "ôm" lấy khối Rubik, ta có thể cần vẽ nó thành hai phần (phần bị che khuất và phần nhìn thấy) hoặc đơn giản là vẽ nó trên cùng một lớp Stack nhưng sau khối Rubik (nếu muốn nó luôn nổi) hoặc chèn vào giữa các layer của khối Rubik (kỹ thuật cực khó với phương pháp Widget-based). Thông thường, vẽ đè lên trên cùng (Always On Top) là chấp nhận được cho mục đích hướng dẫn.

### **7.3. Tối Ưu Hóa Render Loop**

Việc tính toán chiếu tọa độ và vẽ lại CustomPainter phải được thực hiện đồng bộ với tốc độ khung hình. Sử dụng AnimatedBuilder hoặc TickProvider để kích hoạt việc vẽ lại mũi tên mỗi khi khối Rubik hoặc camera di chuyển. Tuy nhiên, cần tránh tính toán lại Path nếu không có sự thay đổi về góc nhìn để tiết kiệm CPU.19

## **8\. Kết Luận và Lộ Trình Triển Khai**

Nghiên cứu này khẳng định rằng việc xây dựng một lõi render 3D cho ứng dụng Rubik trên Flutter là hoàn toàn khả thi và có thể đạt chất lượng xuất sắc nếu chọn đúng hướng tiếp cận.

Phương pháp **Native Widget-Based (Pseudo-3D)** được đánh giá là vượt trội so với flutter\_cube cho các ứng dụng yêu cầu tương tác cao và hiệu năng ổn định. Mặc dù nó đòi hỏi kiến thức toán học sâu về Ma trận và Quaternions để tự xây dựng engine, nhưng đổi lại, nó mang lại sự mượt mà (60+ FPS), khả năng kiểm soát tuyệt đối về Z-sorting, và sự linh hoạt vô song trong việc tích hợp UI/UX hiện đại như các lớp phủ hướng dẫn động.

**Lộ trình kỹ thuật đề xuất:**

1. **Giai đoạn 1 (Core):** Xây dựng hệ thống Matrix4 để quản lý trạng thái 27 khối con và thuật toán Z-sorting thủ công cho Stack.  
2. **Giai đoạn 2 (Interaction):** Triển khai GestureDetector ánh xạ thao tác vuốt sang phép quay trục Euler, tích hợp Quaternions để làm mượt chuyển động.  
3. **Giai đoạn 3 (Logic):** Kết nối với thư viện giải thuật C++ (như min2phase) qua Dart FFI để xử lý logic giải đố.  
4. **Giai đoạn 4 (Polish):** Xây dựng hệ thống Projection để vẽ lớp phủ mũi tên hướng dẫn bằng CustomPainter dựa trên tọa độ thời gian thực.

Đây là nền tảng vững chắc để tạo ra một ứng dụng Rubik đẳng cấp, vượt qua giới hạn của các công cụ render 3D thông thường trên nền tảng Flutter.

#### **Works cited**

1. Phát triển ứng dụng Rubik bằng Flutter  
2. Matrix4 class \- vector\_math library \- Dart API \- Flutter, accessed on January 9, 2026, [https://api.flutter.dev/flutter/package-vector\_math\_vector\_math/Matrix4-class.html](https://api.flutter.dev/flutter/package-vector_math_vector_math/Matrix4-class.html)  
3. Matrix4 class \- vector\_math\_64 library \- Dart API \- Flutter, accessed on January 9, 2026, [https://api.flutter.dev/flutter/package-vector\_math\_vector\_math\_64/Matrix4-class.html](https://api.flutter.dev/flutter/package-vector_math_vector_math_64/Matrix4-class.html)  
4. Advanced Flutter: Matrix4 And Perspective Transformations | Codemagic Blog, accessed on January 9, 2026, [https://blog.codemagic.io/flutter-matrix4-perspective-transformations/](https://blog.codemagic.io/flutter-matrix4-perspective-transformations/)  
5. Perspective on Flutter. Fun with 3D and the Transform widget | by Wm Leler, accessed on January 9, 2026, [https://blog.flutter.dev/perspective-on-flutter-6f832f4d912e](https://blog.flutter.dev/perspective-on-flutter-6f832f4d912e)  
6. Convert world to screen coordinates and vice versa in WebGL | by Oleg Varaksin \- Medium, accessed on January 9, 2026, [https://olegvaraksin.medium.com/convert-world-to-screen-coordinates-and-vice-versa-in-webgl-c1d3f2868086](https://olegvaraksin.medium.com/convert-world-to-screen-coordinates-and-vice-versa-in-webgl-c1d3f2868086)  
7. Transformation Matrix for Projection of 3D Objects into a 2D Plane (Projection Transform), accessed on January 9, 2026, [https://www.mauriciopoppe.com/notes/computer-graphics/viewing/projection-transform/](https://www.mauriciopoppe.com/notes/computer-graphics/viewing/projection-transform/)  
8. Advanced Flutter: Matrix4 And Perspective Transformations | by Deven Joshi \- Medium, accessed on January 9, 2026, [https://medium.com/flutter-community/advanced-flutter-matrix4-and-perspective-transformations-a79404a0d828](https://medium.com/flutter-community/advanced-flutter-matrix4-and-perspective-transformations-a79404a0d828)  
9. flutter\_cube library \- Dart API \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/documentation/flutter\_cube/latest/flutter\_cube/](https://pub.dev/documentation/flutter_cube/latest/flutter_cube/)  
10. Rubik's Cube Slice Rotation : r/Unity3D \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/Unity3D/comments/lmxdbg/rubiks\_cube\_slice\_rotation/](https://www.reddit.com/r/Unity3D/comments/lmxdbg/rubiks_cube_slice_rotation/)  
11. Rubik's Cube \- React Three Fiber Tutorials, accessed on January 9, 2026, [https://sbcode.net/react-three-fiber/rubiks-cube/](https://sbcode.net/react-three-fiber/rubiks-cube/)  
12. Cube sorting issue? : r/gamemaker \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/gamemaker/comments/17ibmlo/cube\_sorting\_issue/](https://www.reddit.com/r/gamemaker/comments/17ibmlo/cube_sorting_issue/)  
13. Exploring Stack and IndexedStack in Flutter | by Deven Joshi \- Medium, accessed on January 9, 2026, [https://medium.com/flutter-community/a-deep-dive-into-stack-in-flutter-3264619b3a77](https://medium.com/flutter-community/a-deep-dive-into-stack-in-flutter-3264619b3a77)  
14. \[LOGIC\] 3D array of a Rubik's Cube : r/learnprogramming \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/learnprogramming/comments/2790j8/logic\_3d\_array\_of\_a\_rubiks\_cube/](https://www.reddit.com/r/learnprogramming/comments/2790j8/logic_3d_array_of_a_rubiks_cube/)  
15. Matrix4 class \- flutter\_cube library \- Dart API \- Pub.dev, accessed on January 9, 2026, [https://pub.dev/documentation/flutter\_cube/latest/flutter\_cube/Matrix4-class.html](https://pub.dev/documentation/flutter_cube/latest/flutter_cube/Matrix4-class.html)  
16. Flutter & Smart Rubik's Cubes: All you need to know | by Branislav Mateáš | Medium, accessed on January 9, 2026, [https://medium.com/@mateas.branislav/flutter-smart-rubiks-cubes-all-you-need-to-know-0e3d1f384049](https://medium.com/@mateas.branislav/flutter-smart-rubiks-cubes-all-you-need-to-know-0e3d1f384049)  
17. Can you detect the 3D point of where a user tapped on the screen? : r/flutterhelp \- Reddit, accessed on January 9, 2026, [https://www.reddit.com/r/flutterhelp/comments/1dugtbj/can\_you\_detect\_the\_3d\_point\_of\_where\_a\_user/](https://www.reddit.com/r/flutterhelp/comments/1dugtbj/can_you_detect_the_3d_point_of_where_a_user/)  
18. globalToLocal method \- RenderBox class \- rendering library \- Dart API \- Flutter, accessed on January 9, 2026, [https://api.flutter.dev/flutter/rendering/RenderBox/globalToLocal.html](https://api.flutter.dev/flutter/rendering/RenderBox/globalToLocal.html)  
19. Making a Curve Arrow through Custom Painting in Flutter | by Sanskar Gupta | Medium, accessed on January 9, 2026, [https://medium.com/@sanskarg.cm.18/making-a-curve-arrow-through-custom-painting-in-flutter-3cb28d230fb3](https://medium.com/@sanskarg.cm.18/making-a-curve-arrow-through-custom-painting-in-flutter-3cb28d230fb3)  
20. Drawing arrows in Flutter, or anything else, based on widget positions \- DEV Community, accessed on January 9, 2026, [https://dev.to/charliefoxtrot/drawing-arrows-in-flutter-or-anything-else-based-on-widget-positions-2883](https://dev.to/charliefoxtrot/drawing-arrows-in-flutter-or-anything-else-based-on-widget-positions-2883)