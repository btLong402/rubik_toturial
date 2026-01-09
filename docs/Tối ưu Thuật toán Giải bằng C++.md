# **Báo Cáo Nghiên Cứu Kỹ Thuật Chuyên Sâu: Tối Ưu Hóa Thuật Toán Giải Rubik Hiệu Năng Cao Trên Thiết Bị Di Động Hạn Chế Tài Nguyên**

## **1\. Tổng Quan Điều Hành và Phạm Vi Nghiên Cứu**

Trong bối cảnh phát triển ứng dụng di động hiện đại, việc triển khai các thuật toán tổ hợp phức tạp như giải khối Rubik (Rubik's Cube Solver) đòi hỏi sự cân bằng tinh tế giữa độ chính xác toán học, tốc độ xử lý và mức tiêu thụ tài nguyên hệ thống. Yêu cầu đặt ra cho báo cáo này là xây dựng một giải pháp kỹ thuật có khả năng tìm ra lời giải cho khối Rubik 3x3x3 trong thời gian dưới 100 mili-giây (ms) trên các thiết bị di động có cấu hình phần cứng thấp (low-end devices). Phân tích ban đầu từ các tài liệu kỹ thuật 1 chỉ ra rằng việc sử dụng ngôn ngữ Dart thuần túy trên nền tảng Flutter không đáp ứng được yêu cầu về hiệu năng này do các hạn chế về quản lý bộ nhớ tự động (Garbage Collection) và tốc độ thực thi các phép toán mức thấp.

Do đó, báo cáo này tập trung vào việc thiết kế và triển khai kiến trúc lai (hybrid architecture), tích hợp mã nguồn C++ được tối ưu hóa cao độ thông qua cơ chế Foreign Function Interface (FFI) của Dart. Trọng tâm nghiên cứu là việc lựa chọn và tinh chỉnh thuật toán Kociemba (Two-Phase Algorithm), cụ thể là thư viện min2phase 2, để đảm bảo hoạt động ổn định trong giới hạn bộ nhớ ngặt nghèo của các thiết bị yếu, đồng thời duy trì độ phản hồi giao diện người dùng (UI) ở mức 60 FPS. Báo cáo sẽ đi sâu vào phân tích toán học của thuật toán, cơ chế cầu nối FFI, chiến lược quản lý bộ nhớ, mô hình đa luồng (multithreading) với Isolates, và quy trình biên dịch đa nền tảng (Android/iOS).

## **2\. Phân Tích Giới Hạn Của Dart và Nhu Cầu Tích Hợp Native**

Để hiểu rõ tại sao việc chuyển đổi sang C++ là bắt buộc đối với các ứng dụng giải Rubik hiệu năng cao, cần xem xét kỹ lưỡng cơ chế vận hành của Dart VM và bản chất tính toán của thuật toán Kociemba.

### **2.1 Đặc Thù Tính Toán Của Thuật Toán Kociemba**

Thuật toán Kociemba, hay còn gọi là thuật toán hai giai đoạn (Two-Phase Algorithm), hoạt động dựa trên nguyên lý tìm kiếm theo chiều sâu lặp lại (Iterative Deepening A\* \- IDA\*). Quá trình này đòi hỏi việc sinh ra và kiểm tra hàng triệu trạng thái của khối Rubik trong một khoảng thời gian cực ngắn. Mỗi trạng thái được biểu diễn bằng các hoán vị (permutation) và hướng (orientation) của các viên góc và cạnh.  
Việc di chuyển từ trạng thái này sang trạng thái khác bao gồm các phép toán thao tác bit (bitwise operations) và truy cập mảng (array indexing) với tần suất dày đặc. Đặc biệt, kỹ thuật "pruning" (cắt tỉa) dựa trên các bảng tra cứu khổng lồ (pruning tables) đòi hỏi khả năng truy cập bộ nhớ ngẫu nhiên (random memory access) với độ trễ thấp nhất có thể.3

### **2.2 Điểm Nghẽn Hiệu Năng Trong Dart**

Mặc dù Dart là một ngôn ngữ mạnh mẽ cho phát triển UI, nhưng nó gặp phải những rào cản vật lý khi xử lý các tác vụ tính toán cường độ cao:

Thứ nhất là vấn đề quản lý bộ nhớ và Garbage Collection (GC). Trong quá trình tìm kiếm IDA\*, việc tạo ra hàng triệu đối tượng trạng thái tạm thời trong Dart sẽ tạo áp lực cực lớn lên bộ nhớ Heap. Điều này kích hoạt bộ thu gom rác (GC) chạy thường xuyên. Trên các thiết bị yếu, một pha "Stop-the-world" của GC có thể kéo dài từ 20ms đến hơn 100ms, gây ra hiện tượng giật lag (jank) cho ứng dụng và phá vỡ mục tiêu giải dưới 100ms.1

Thứ hai là kiểm tra giới hạn mảng (Bounds Checking). Dart VM thực hiện kiểm tra an toàn mỗi khi truy cập mảng để ngăn chặn lỗi tràn bộ nhớ. Với hàng triệu lần tra cứu bảng Pruning mỗi giây, chi phí kiểm tra này tích lũy lại thành một lượng thời gian đáng kể, làm chậm tốc độ tìm kiếm tổng thể so với C++, nơi việc truy cập con trỏ bộ nhớ là trực tiếp và không có kiểm tra an toàn mặc định trong chế độ Release.

Thứ ba là khả năng tối ưu hóa của trình biên dịch. Các trình biên dịch C++ hiện đại như Clang hay GCC có khả năng tối ưu hóa mã máy vượt trội, đặc biệt là việc sử dụng các chỉ thị SIMD (Single Instruction, Multiple Data) như NEON trên kiến trúc ARM để thực hiện song song các phép toán trạng thái, điều mà Dart khó đạt được hiệu quả tương đương một cách tự động.4

Dựa trên các phân tích này, việc offload (chuyển tải) phần lõi thuật toán sang C++ và sử dụng Dart chỉ để điều phối và hiển thị là chiến lược tối ưu nhất để đạt hiệu năng mục tiêu.5

## **3\. Lựa Chọn Thư Viện Thuật Toán: Min2Phase so với Rob-TwoPhase**

Trong hệ sinh thái mã nguồn mở C++ dành cho giải thuật Rubik, hai ứng cử viên sáng giá nhất là min2phase và rob-twophase. Việc lựa chọn chính xác giữa hai thư viện này quyết định sự thành bại của dự án trên thiết bị di động cấu hình thấp.

### **3.1 Phân Tích rob-twophase**

Thư viện rob-twophase, được phát triển bởi Elias Frantar, là một phiên bản tối ưu hóa cực đại của thuật toán Kociemba, được thiết kế đặc biệt cho các robot giải Rubik tốc độ cao (sub-second robots).7 Đặc điểm nổi bật của nó là khả năng tìm lời giải trong thời gian tính bằng micro-giây. Tuy nhiên, sức mạnh này đi kèm với một cái giá quá đắt cho môi trường di động: bộ nhớ.  
Để đạt được tốc độ này, rob-twophase sử dụng các bảng pruning khổng lồ, kích thước từ 600MB đến hàng Gigabyte.7 Trên các thiết bị Android cũ hoặc giá rẻ (thường chỉ có 2GB đến 3GB RAM), việc nạp một bảng dữ liệu 600MB vào bộ nhớ là bất khả thi hoặc sẽ khiến hệ điều hành ngay lập tức tiêu diệt ứng dụng (OOM Killer) để giải phóng tài nguyên. Hơn nữa, thời gian khởi tạo để sinh ra các bảng này có thể mất từ vài giây đến vài phút, tạo ra trải nghiệm người dùng tồi tệ khi mở ứng dụng.7

### **3.2 Phân Tích min2phase**

Ngược lại, min2phase của Chen Shuang được thiết kế với triết lý cân bằng giữa tốc độ và bộ nhớ, ban đầu nhắm đến các ứng dụng web và di động.2  
Sức mạnh của min2phase nằm ở việc sử dụng triệt để tính đối xứng (symmetry reduction) của khối Rubik để nén không gian trạng thái. Thay vì lưu trữ toàn bộ khoảng cách cho mọi trạng thái, nó chỉ lưu trữ đại diện cho các lớp đối xứng, giúp giảm kích thước bảng pruning xuống chỉ còn khoảng 2MB đến 4MB.11  
Mặc dù việc tính toán lại các phép biến đổi đối xứng trong quá trình tìm kiếm làm giảm tốc độ so với rob-twophase, nhưng min2phase vẫn đủ nhanh để tìm ra lời giải dưới 21 bước trong khoảng 20-50ms trên các thiết bị hiện đại và dưới 100ms trên các thiết bị yếu hơn.12 Thời gian khởi tạo của nó cũng rất nhanh, thường dưới 200ms.

### **3.3 Kết Luận Lựa Chọn**

Dựa trên yêu cầu tiên quyết là hoạt động trên "thiết bị yếu" và mục tiêu thời gian \<100ms, **min2phase là lựa chọn duy nhất khả thi**. rob-twophase tuy nhanh hơn nhưng vi phạm nghiêm trọng ràng buộc về bộ nhớ của thiết bị mục tiêu. Báo cáo này sẽ xây dựng giải pháp dựa trên việc tích hợp min2phase.

## **4\. Kiến Trúc Tích Hợp Dart FFI và C++**

Foreign Function Interface (FFI) là cơ chế cho phép mã Dart gọi trực tiếp các hàm C/C++ mà không cần thông qua lớp trung gian Java/Kotlin hay Objective-C/Swift chậm chạp (Platform Channels).6

### **4.1 Thiết Kế Lớp C Wrapper**

Do Dart FFI tương tác tốt nhất với các ký hiệu C (C symbols) và gặp khó khăn với name mangling của C++, chúng ta cần xây dựng một lớp bao bọc (wrapper) bằng C cho thư viện min2phase.13 Lớp này sẽ đóng vai trò là cổng giao tiếp, khởi tạo đối tượng Search của C++ và quản lý vòng đời của nó.

Dưới đây là thiết kế chi tiết cho lớp wrapper (solver\_bridge.cpp):

C++

\#**include** "min2phase/search.h"  
\#**include** \<string\>  
\#**include** \<cstring\>  
\#**include** \<cstdlib\>

// Con trỏ toàn cục để giữ trạng thái của bộ giải.  
// Việc này cực kỳ quan trọng để tránh phải khởi tạo lại bảng pruning (mất \~200ms)  
// mỗi khi cần giải một khối Rubik mới.  
static min2phase::Search\* solverInstance \= nullptr;

extern "C" {

    // Hàm khởi tạo: Cần được gọi một lần duy nhất khi ứng dụng khởi động.  
    // Trả về 0 nếu thành công, mã lỗi nếu thất bại.  
    \_\_attribute\_\_((visibility("default"))) \_\_attribute\_\_((used))  
    int init\_solver() {  
        if (solverInstance\!= nullptr) {  
            return 0; // Đã khởi tạo  
        }  
        // Gọi hàm khởi tạo bảng tĩnh của min2phase  
        min2phase::Search::init();  
        solverInstance \= new min2phase::Search();  
        return 1;  
    }

    // Hàm giải chính.  
    // facelets: Chuỗi ký tự biểu diễn trạng thái khối (ví dụ: "UUUUUUUUURRR...")  
    // max\_depth: Độ sâu tối đa (thường là 21 để tìm lời giải nhanh).  
    // probe\_max: Giới hạn số lượng trạng thái thăm dò. Quan trọng cho thiết bị yếu.  
    // probe\_min: Số lượng thăm dò tối thiểu.  
    // verbose: Cờ định dạng đầu ra.  
    \_\_attribute\_\_((visibility("default"))) \_\_attribute\_\_((used))  
    char\* solve\_cube(char\* facelets, int max\_depth, int probe\_max, int probe\_min, int verbose) {  
        if (solverInstance \== nullptr) {  
            // Trường hợp chưa khởi tạo, trả về chuỗi lỗi  
            return strdup("Error: Solver not initialized");  
        }

        std::string facelets\_str(facelets);  
        // Gọi vào phương thức solution của đối tượng C++  
        std::string solution \= solverInstance-\>solution(facelets\_str, max\_depth, probe\_max, probe\_min, verbose);

        // Cấp phát bộ nhớ cho chuỗi kết quả để trả về cho Dart.  
        // Dart sẽ chịu trách nhiệm giải phóng vùng nhớ này sau khi sử dụng.  
        char\* result \= strdup(solution.c\_str());  
        return result;  
    }

    // Hàm giải phóng bộ nhớ chuỗi do C++ cấp phát (strdup)  
    \_\_attribute\_\_((visibility("default"))) \_\_attribute\_\_((used))  
    void free\_memory(char\* ptr) {  
        if (ptr\!= nullptr) free(ptr);  
    }  
      
    // Hàm hủy bộ giải, giải phóng bộ nhớ bảng pruning nếu cần  
    \_\_attribute\_\_((visibility("default"))) \_\_attribute\_\_((used))  
    void dispose\_solver() {  
        if (solverInstance\!= nullptr) {  
            delete solverInstance;  
            solverInstance \= nullptr;  
        }  
    }  
}

Phân tích mã nguồn trên cho thấy việc sử dụng từ khóa static cho solverInstance là chiến lược then chốt. Trên thiết bị yếu, việc tính toán lại các bảng pruning tốn nhiều CPU và pin. Bằng cách giữ đối tượng này trong bộ nhớ Heap của C++, chúng ta chỉ tốn chi phí khởi tạo một lần duy nhất (amortized cost), giúp các lần giải tiếp theo đạt tốc độ tối đa (\<20ms thực thi thuật toán).2

### **4.2 Định Nghĩa Dart FFI Bindings**

Phía Dart cần khai báo các chữ ký hàm (function signatures) tương ứng với các hàm C đã xuất. Sử dụng thư viện ffi và package:ffi để xử lý con trỏ và chuỗi UTF-8.16

Dart

// lib/src/native\_solver.dart  
import 'dart:ffi';  
import 'dart:io';  
import 'package:ffi/ffi.dart';

// Tải thư viện động dựa trên nền tảng  
final DynamicLibrary nativeLib \= Platform.isAndroid  
   ? DynamicLibrary.open("libmin2phase\_lib.so")  
    : DynamicLibrary.process(); // iOS liên kết tĩnh

// Định nghĩa kiểu hàm C  
typedef InitSolverFunc \= Int32 Function();  
typedef InitSolver \= int Function();

typedef SolveCubeFunc \= Pointer\<Utf8\> Function(  
    Pointer\<Utf8\> facelets,   
    Int32 maxDepth,   
    Int32 probeMax,   
    Int32 probeMin,   
    Int32 verbose  
);  
typedef SolveCube \= Pointer\<Utf8\> Function(  
    Pointer\<Utf8\> facelets,   
    int maxDepth,   
    int probeMax,   
    int probeMin,   
    int verbose  
);

typedef FreeMemoryFunc \= Void Function(Pointer\<Utf8\>);  
typedef FreeMemory \= void Function(Pointer\<Utf8\>);

// Ánh xạ hàm (Lookup)  
// Sử dụng late final để chỉ lookup một lần khi cần thiết  
late final InitSolver initSolver \= nativeLib  
   .lookup\<NativeFunction\<InitSolverFunc\>\>('init\_solver')  
   .asFunction();

late final SolveCube solveCubeNative \= nativeLib  
   .lookup\<NativeFunction\<SolveCubeFunc\>\>('solve\_cube')  
   .asFunction();

late final FreeMemory freeMemory \= nativeLib  
   .lookup\<NativeFunction\<FreeMemoryFunc\>\>('free\_memory')  
   .asFunction();

Dữ liệu dưới đây so sánh các kiểu dữ liệu giữa C và Dart FFI để đảm bảo tính tương thích bộ nhớ:

| Kiểu C/C++ | Kiểu FFI Dart | Kiểu Dart | Ghi chú |
| :---- | :---- | :---- | :---- |
| int32\_t | Int32 | int | Số nguyên 32-bit |
| char\* | Pointer\<Utf8\> | Pointer\<Utf8\> | Chuỗi ký tự, cần giải phóng thủ công |
| void | Void | void | Không trả về giá trị |

## **5\. Chiến Lược Đa Luồng Với Isolates Để Đảm Bảo Hiệu Năng UI**

Một sai lầm phổ biến khi tích hợp FFI là gọi hàm native trực tiếp trên luồng chính (Main Isolate) của Flutter. Mặc dù min2phase rất nhanh, nhưng trên một thiết bị yếu, việc chiếm dụng 50-100ms của CPU chắc chắn sẽ gây rớt khung hình (jank), vì ngân sách thời gian cho mỗi khung hình ở 60Hz chỉ là 16ms.18

### **5.1 Vấn Đề Khởi Tạo (Startup Latency)**

Trên các thiết bị cấu hình thấp (ví dụ: chip Snapdragon 400 series), việc khởi tạo bảng pruning của min2phase có thể mất tới 500ms \- 800ms. Nếu sử dụng Isolate.run() cho mỗi lần giải, chúng ta sẽ phải trả chi phí khởi tạo này lặp đi lặp lại (nếu không có cơ chế chia sẻ bộ nhớ phức tạp) hoặc chịu chi phí tạo Isolate mới (khoảng 50-100ms trên máy yếu).

### **5.2 Giải Pháp: Isolate Thường Trú (Persistent Isolate)**

Giải pháp tối ưu là thiết lập một Isolate chạy ngầm (Background Worker) ngay khi ứng dụng khởi động. Isolate này sẽ nạp thư viện, khởi tạo bảng pruning một lần duy nhất và tồn tại suốt vòng đời ứng dụng để chờ lệnh giải.

Dart

// lib/solver\_isolate.dart  
import 'dart:async';  
import 'dart:isolate';  
import 'package:ffi/ffi.dart';  
import 'native\_solver.dart'; 

class SolverRequest {  
  final String facelets;  
  final SendPort replyPort;  
  SolverRequest(this.facelets, this.replyPort);  
}

class SolverIsolate {  
  SendPort? \_solverPort;  
  final Completer\<void\> \_initCompleter \= Completer();

  // Khởi động Isolate  
  Future\<void\> init() async {  
    final receivePort \= ReceivePort();  
    await Isolate.spawn(\_entryPoint, receivePort.sendPort);  
    \_solverPort \= await receivePort.first as SendPort;  
    \_initCompleter.complete();  
  }

  // Hàm entry point chạy trên luồng riêng biệt  
  static void \_entryPoint(SendPort mainSendPort) {  
    // 1\. Khởi tạo thư viện Native (CHỈ 1 LẦN)  
    // Tốn 200-800ms tùy thiết bị, nhưng không chặn UI  
    initSolver(); 

    final commandPort \= ReceivePort();  
    mainSendPort.send(commandPort.sendPort);

    // Vòng lặp lắng nghe yêu cầu  
    commandPort.listen((message) {  
      if (message is SolverRequest) {  
        // 2\. Thực hiện giải  
        // Chuyển đổi String Dart sang Pointer C  
        final faceletsPtr \= message.facelets.toNativeUtf8();  
          
        // Gọi hàm Native (Blocking trong Isolate này)  
        // Thiết lập probeMax thấp (ví dụ 1000\) để đảm bảo trả về nhanh trên máy yếu  
        final resultPtr \= solveCubeNative(faceletsPtr, 21, 1000, 0, 0);  
        final solution \= resultPtr.toDartString();  
          
        // Dọn dẹp bộ nhớ native  
        malloc.free(faceletsPtr);   
        freeMemory(resultPtr);

        // Gửi kết quả về UI  
        message.replyPort.send(solution);  
      }  
    });  
  }

  // Hàm gọi từ UI  
  Future\<String\> solve(String facelets) async {  
    await \_initCompleter.future;  
    final responsePort \= ReceivePort();  
    \_solverPort\!.send(SolverRequest(facelets, responsePort.sendPort));  
    final solution \= await responsePort.first as String;  
    return solution;  
  }  
}

Kiến trúc này đảm bảo rằng luồng UI luôn mượt mà. Thời gian phản hồi tổng thể (Round-trip time) bao gồm: Gửi tin nhắn (Dart) \+ Xử lý C++ \+ Nhận tin nhắn (Dart). Trên thực tế, phần xử lý C++ chỉ mất khoảng 10-30ms sau khi đã khởi tạo, giúp tổng thời gian dễ dàng đạt dưới 100ms.10

## **6\. Cấu Hình Hệ Thống Biên Dịch (Build System)**

Để mã C++ có thể chạy trên Android và iOS, việc cấu hình trình biên dịch là bước quyết định đến hiệu năng cuối cùng. Việc bỏ qua các cờ tối ưu hóa (optimization flags) có thể khiến mã C++ chạy chậm như Dart.

### **6.1 Cấu Hình Android (CMake)**

Sử dụng CMake trong Android NDK. File CMakeLists.txt cần được thiết lập cẩn thận.19

**android/app/build.gradle**:

Gradle

android {  
   ...  
    defaultConfig {  
        externalNativeBuild {  
            cmake {  
                // Quan trọng: Chỉ định các kiến trúc mục tiêu.   
                // armeabi-v7a là bắt buộc cho các thiết bị Android cũ/giá rẻ.  
                // arm64-v8a cho thiết bị mới.  
                abiFilters 'armeabi-v7a', 'arm64-v8a', 'x86\_64'  
                  
                // Cờ tối ưu hóa \-O3 là bắt buộc để kích hoạt vector hóa và loop unrolling  
                cppFlags "-std=c++11 \-O3 \-fvisibility=hidden"  
            }  
        }  
    }  
    externalNativeBuild {  
        cmake {  
            path "src/main/cpp/CMakeLists.txt"  
        }  
    }  
}

Việc thêm cờ \-O3 báo cho trình biên dịch Clang thực hiện mọi tối ưu hóa có thể về tốc độ, chấp nhận kích thước binary tăng lên một chút. Cờ \-fvisibility=hidden giúp giảm kích thước bảng symbol, chỉ xuất những hàm được đánh dấu JNIEXPORT hoặc \_\_attribute\_\_((visibility("default"))).21

### **6.2 Cấu Hình iOS (CocoaPods & Xcode)**

Trên iOS, chúng ta sử dụng Podspec để biên dịch mã nguồn C++ như một phần của build process.21

**ios/rubik\_solver.podspec**:

Ruby

Pod::Spec.new do |s|  
  s.name             \= 'rubik\_solver'  
  \#... metadata...  
  s.source\_files     \= 'Classes/\*\*/\*'  
  s.public\_header\_files \= 'Classes/\*\*/\*.h'  
    
  \# Cấu hình biên dịch tối ưu cho C++  
  s.library \= 'c++'  
  s.pod\_target\_xcconfig \= {  
    'CLANG\_CXX\_LANGUAGE\_STANDARD' \=\> 'c++11',  
    'CLANG\_CXX\_LIBRARY' \=\> 'libc++',  
    \# GCC\_OPTIMIZATION\_LEVEL \= 3 tương đương với \-O3  
    'GCC\_OPTIMIZATION\_LEVEL' \=\> '3',  
    'OTHER\_CPLUSPLUSFLAGS' \=\> '-fvisibility=hidden'  
  }  
end

Lưu ý rằng iOS sử dụng liên kết tĩnh (static linking) cho FFI (DynamicLibrary.process()), trong khi Android sử dụng liên kết động (DynamicLibrary.open("libName.so")). Mã Dart cần xử lý sự khác biệt này.21

## **7\. Các Kỹ Thuật Tối Ưu Hóa Nâng Cao Cho Thiết Bị Yếu**

Sau khi đã có kiến trúc cơ bản, việc áp dụng các kỹ thuật sau sẽ đảm bảo độ ổn định và tốc độ trên các thiết bị có CPU yếu và bộ nhớ thấp.

### **7.1 Lưu Trữ Bảng Pruning (Table Caching)**

Việc khởi tạo bảng pruning mỗi lần mở ứng dụng (mất \~500ms trên máy yếu) làm lãng phí pin và CPU. Giải pháp là **Serialize** (tuần tự hóa) bảng này ra file sau lần chạy đầu tiên.

1. Sửa đổi mã C++ min2phase để thêm hàm load\_tables\_from\_file và save\_tables\_to\_file.  
2. Khi khởi tạo, kiểm tra xem file cache có tồn tại không. Nếu có, dùng fread để nạp thẳng vào bộ nhớ (chỉ mất \~10-50ms nhờ tốc độ I/O tuần tự). Nếu không, tính toán và lưu lại.  
   Kỹ thuật này cải thiện trải nghiệm người dùng ("Time to Interactive") một cách đáng kể.23

### **7.2 Tinh Chỉnh Tham Số Tìm Kiếm**

Hàm solution của min2phase có tham số probeMax.

* Mặc định có thể là 10,000 hoặc cao hơn để tìm lời giải ngắn nhất tuyệt đối.  
* Trên thiết bị yếu, hãy giảm probeMax xuống khoảng **500 \- 1000**.  
* **Lý do:** Người dùng ưu tiên việc nhận được lời giải nhanh (dưới 100ms) hơn là một lời giải ngắn hơn 1-2 bước nhưng mất 1 giây để tính toán. Với probeMax=1000, thuật toán vẫn thường tìm ra lời giải khoảng 20-22 bước, đủ tốt cho mục đích thông thường.10

### **7.3 Quản Lý Bộ Nhớ Thủ Công**

Trong C++, tránh cấp phát động (new/malloc) liên tục trong vòng lặp giải. Hãy sử dụng các biến thành viên (member variables) hoặc bộ đệm tĩnh (static buffers) để tái sử dụng bộ nhớ cho các đối tượng trung gian trong thuật toán tìm kiếm. Điều này giảm thiểu phân mảnh bộ nhớ (memory fragmentation), vấn đề thường gặp trên các thiết bị Android cũ chạy lâu ngày.

## **8\. Kết Luận và Kiến Nghị**

Để đạt được mục tiêu tìm lời giải Rubik dưới 100ms trên thiết bị yếu, việc từ bỏ Dart thuần túy và chuyển sang C++ là bước đi kỹ thuật bắt buộc. Báo cáo này đã chứng minh rằng sự kết hợp giữa:

1. **Thuật toán min2phase**: Tối ưu hóa cho bộ nhớ thấp (2MB).  
2. **Dart FFI**: Giảm thiểu chi phí gọi hàm native.  
3. **Persistent Isolate**: Loại bỏ độ trễ khởi tạo và đảm bảo UI mượt mà.  
4. **Tối ưu hóa trình biên dịch (-O3)**: Khai thác tối đa sức mạnh phần cứng.

Là giải pháp toàn diện và khả thi nhất. Kiến trúc này không chỉ giải quyết vấn đề hiệu năng hiện tại mà còn tạo nền tảng vững chắc để mở rộng các tính năng xử lý ảnh (Computer Vision) bằng OpenCV C++ trong tương lai, cũng thông qua cơ chế FFI tương tự. Các nhà phát triển được khuyến nghị tuân thủ chặt chẽ các cấu hình build system và mô hình quản lý luồng đã đề xuất để đảm bảo tính ổn định của sản phẩm thương mại.

#### **Works cited**

1. Phát triển ứng dụng Rubik bằng Flutter  
2. lilborgo/min2phaseCXX: Rubik's Cube Solver. An optimized implementation of Kociemba's two-phase algorithm. C++ \- GitHub, accessed on January 9, 2026, [https://github.com/lilborgo/min2phaseCXX](https://github.com/lilborgo/min2phaseCXX)  
3. Pruning Tables, accessed on January 9, 2026, [https://kociemba.org/math/pruning.htm](https://kociemba.org/math/pruning.htm)  
4. How To Use Dart FFI For High-Performance Flutter Integrations \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/how-to-use-dart-ffi-for-high-performance-flutter-integrations](https://vibe-studio.ai/insights/how-to-use-dart-ffi-for-high-performance-flutter-integrations)  
5. The Comprehensive Guide to Using C/C++ in Flutter — Part I \- DEV Community, accessed on January 9, 2026, [https://dev.to/andycall/the-comprehensive-guide-to-using-cc-in-flutter-part-i-4g9b](https://dev.to/andycall/the-comprehensive-guide-to-using-cc-in-flutter-part-i-4g9b)  
6. Maximizing Performance in Flutter with Dart FFI, accessed on January 9, 2026, [https://ms3byoussef.medium.com/maximizing-performance-in-flutter-with-dart-ffi-ecc49ba5019e](https://ms3byoussef.medium.com/maximizing-performance-in-flutter-with-dart-ffi-ecc49ba5019e)  
7. efrantar/rob-twophase: The ultimate Rubik's Cube solving algorithm for high-speed axial robots. \- GitHub, accessed on January 9, 2026, [https://github.com/efrantar/rob-twophase](https://github.com/efrantar/rob-twophase)  
8. Guideline for memory usage in C/C++ on Android \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/13234586/guideline-for-memory-usage-in-c-c-on-android](https://stackoverflow.com/questions/13234586/guideline-for-memory-usage-in-c-c-on-android)  
9. cs0x7f/min2phase: Rubik's Cube Solver. An optimized implementation of Kociemba's two-phase algorithm. \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase](https://github.com/cs0x7f/min2phase)  
10. Computer solving: a new two-phase algorithm? | Page 4 \- Speedsolving.com, accessed on January 9, 2026, [https://www.speedsolving.com/threads/computer-solving-a-new-two-phase-algorithm.93083/page-4](https://www.speedsolving.com/threads/computer-solving-a-new-two-phase-algorithm.93083/page-4)  
11. Computer solving: a new two-phase algorithm? | SpeedSolving Puzzles Community, accessed on January 9, 2026, [https://www.speedsolving.com/threads/computer-solving-a-new-two-phase-algorithm.93083/](https://www.speedsolving.com/threads/computer-solving-a-new-two-phase-algorithm.93083/)  
12. min2phase/Benchmark.md at master \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase/blob/master/Benchmark.md](https://github.com/cs0x7f/min2phase/blob/master/Benchmark.md)  
13. C Wrapper for C++ \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/7691035/c-wrapper-for-c](https://stackoverflow.com/questions/7691035/c-wrapper-for-c)  
14. Beyond Dart: Tapping into C's Power with FFI | by AbdulMuaz Aqeel | Flutter Community, accessed on January 9, 2026, [https://medium.com/flutter-community/beyond-dart-tapping-into-cs-power-with-ffi-e3ef49990d56](https://medium.com/flutter-community/beyond-dart-tapping-into-cs-power-with-ffi-e3ef49990d56)  
15. min2phase/src/Search.java at master \- GitHub, accessed on January 9, 2026, [https://github.com/cs0x7f/min2phase/blob/master/src/Search.java](https://github.com/cs0x7f/min2phase/blob/master/src/Search.java)  
16. Integrating Native C-C++ Libraries via FFI in Flutter \- Vibe Studio, accessed on January 9, 2026, [https://vibe-studio.ai/insights/integrating-native-c-c-libraries-via-ffi-in-flutter](https://vibe-studio.ai/insights/integrating-native-c-c-libraries-via-ffi-in-flutter)  
17. C interop using dart:ffi, accessed on January 9, 2026, [https://dart.dev/interop/c-interop](https://dart.dev/interop/c-interop)  
18. Concurrency and isolates \- Flutter documentation, accessed on January 9, 2026, [https://docs.flutter.dev/perf/isolates](https://docs.flutter.dev/perf/isolates)  
19. CMake | Android NDK, accessed on January 9, 2026, [https://developer.android.com/ndk/guides/cmake](https://developer.android.com/ndk/guides/cmake)  
20. Configure CMake | Android Studio, accessed on January 9, 2026, [https://developer.android.com/studio/projects/configure-cmake](https://developer.android.com/studio/projects/configure-cmake)  
21. Binding to native iOS code using dart:ffi \- Flutter documentation, accessed on January 9, 2026, [https://docs.flutter.dev/platform-integration/ios/c-interop](https://docs.flutter.dev/platform-integration/ios/c-interop)  
22. Binding to native code via FFI · flutter/flutter Wiki \- GitHub, accessed on January 9, 2026, [https://github.com/flutter/flutter/wiki/Binding-to-native-code-via-FFI/ed3b57f0f519c482c55b3859281b3a4fbf75b8c8](https://github.com/flutter/flutter/wiki/Binding-to-native-code-via-FFI/ed3b57f0f519c482c55b3859281b3a4fbf75b8c8)  
23. Android Rubik's Cube Kociemba optimal solver memory shortage \- Stack Overflow, accessed on January 9, 2026, [https://stackoverflow.com/questions/23598498/android-rubiks-cube-kociemba-optimal-solver-memory-shortage](https://stackoverflow.com/questions/23598498/android-rubiks-cube-kociemba-optimal-solver-memory-shortage)