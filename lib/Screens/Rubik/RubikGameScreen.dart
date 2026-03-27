import 'dart:math';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:vector_math/vector_math_64.dart' as vector;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ==========================================================
// 1. CẤU TRÚC DỮ LIỆU
// ==========================================================

enum Face { top, bottom, left, right, front, back }

class MoveStep
{
  final String axis;
  final int layer;
  final bool clockwise;
  final String notation;

  MoveStep(this.axis, this.layer, this.clockwise, this.notation);
}

class DrawFace
{
  List<Offset> points;
  double zDepth;
  Color color;
  bool isSticker;
  String? label;

  DrawFace({
    required this.points,
    required this.zDepth,
    required this.color,
    this.isSticker = false,
    this.label,
  });
}

class Cubie
{
  vector.Vector3 position;
  Map<Face, Color> colors;

  Cubie(this.position, this.colors);
}

// ==========================================================
// 2. MÀN HÌNH CHÍNH
// ==========================================================

class RubikGameScreen extends StatefulWidget
{
  const RubikGameScreen({Key? key}) : super(key: key);

  @override
  State<RubikGameScreen> createState() => _RubikGameScreenState();
}

class _RubikGameScreenState extends State<RubikGameScreen> with SingleTickerProviderStateMixin
{
  // Camera angles
  double _rx = -0.6;
  double _ry = -0.5;

  List<Cubie> _cubies = [];
  List<MoveStep> _history = [];

  // Trạng thái hệ thống
  bool _isBusy = false;       // Đang bận (chung)
  bool _isScrambling = false; // Đang xáo trộn
  bool _isAutoSolving = false;// Đang dùng AI giải
  bool _isThinking = false;   // Đang chờ API

  // Timer & Record
  Stopwatch _stopwatch = Stopwatch();
  Timer? _timer;
  String _timeStr = "00:00:00";
  int _bestRecordMillis = -1;

  // Model Gemini
  GenerativeModel? _geminiModel;

  @override
  void initState()
  {
    super.initState();
    _initRubik();
    _initGemini();
    _loadBestRecord();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // --- LƯU TRỮ KỶ LỤC ---
  void _loadBestRecord() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _bestRecordMillis = prefs.getInt('best_rubik_time') ?? -1;
    });
  }

  void _saveBestRecord(int millis) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('best_rubik_time', millis);
    setState(() {
      _bestRecordMillis = millis;
    });
  }

  String _formatMillis(int millis) {
    if (millis < 0) return "--:--";
    int seconds = (millis / 1000).floor();
    int minutes = (seconds / 60).floor();
    int remainSeconds = seconds % 60;
    int centiSeconds = (millis % 1000) ~/ 10;
    return '${minutes.toString().padLeft(2, '0')}:${remainSeconds.toString().padLeft(2, '0')}:${centiSeconds.toString().padLeft(2, '0')}';
  }

  // --- KHỞI TẠO ---
  void _initGemini() {
    final apiKey = dotenv.env['GEMINI_API_KEY'];
    if (apiKey == null || apiKey.isEmpty) {
      print("CẢNH BÁO: Chưa có API Key trong file .env");
      return;
    }
    _geminiModel = GenerativeModel(model: 'gemini-2.5-flash', apiKey: apiKey);
  }

  void _initRubik()
  {
    _cubies.clear();
    _history.clear();
    _resetTimer();

    for (int x = -1; x <= 1; x++)
    {
      for (int y = -1; y <= 1; y++)
      {
        for (int z = -1; z <= 1; z++)
        {
          if (x == 0 && y == 0 && z == 0) continue;

          Map<Face, Color> faceColors = {};
          if (x == 1) faceColors[Face.right] = Colors.red;
          if (x == -1) faceColors[Face.left] = Colors.orange;
          if (y == 1) faceColors[Face.bottom] = Colors.yellow;
          if (y == -1) faceColors[Face.top] = Colors.white;
          if (z == 1) faceColors[Face.front] = Colors.green;
          if (z == -1) faceColors[Face.back] = Colors.blue;

          _cubies.add(Cubie(
              vector.Vector3(x.toDouble(), y.toDouble(), z.toDouble()),
              faceColors
          ));
        }
      }
    }
    setState(() {});
  }

  // --- LOGIC TIMER ---
  void _startTimer() {
    if (_stopwatch.isRunning) return;
    _stopwatch.start();
    _timer = Timer.periodic(const Duration(milliseconds: 30), (timer) {
      setState(() {
        _timeStr = _formatMillis(_stopwatch.elapsedMilliseconds);
      });
    });
  }

  void _stopTimer() {
    if (!_stopwatch.isRunning) return;
    _stopwatch.stop();
    _timer?.cancel();
    setState(() {
      _timeStr = _formatMillis(_stopwatch.elapsedMilliseconds);
    });
  }

  void _resetTimer() {
    _stopwatch.stop();
    _stopwatch.reset();
    _timer?.cancel();
    _timeStr = "00:00:00";
  }

  // --- KIỂM TRA TRẠNG THÁI GAME ---
  void _checkGameState() {
    bool isSolved = _checkWin();

    if (_isScrambling || _isAutoSolving || _isThinking) {
      return;
    }

    if (isSolved) {
      if (_stopwatch.isRunning) {
        _stopTimer();
        _handleWin();
      }
    } else {
      if (!_stopwatch.isRunning) {
        _resetTimer();
        _startTimer();
      }
    }
  }

  bool _checkWin() {
    for (var cubie in _cubies) {
      if (cubie.position.x > 0.9 && cubie.colors[Face.right] != Colors.red) return false;
      if (cubie.position.x < -0.9 && cubie.colors[Face.left] != Colors.orange) return false;
      if (cubie.position.y < -0.9 && cubie.colors[Face.top] != Colors.white) return false;
      if (cubie.position.y > 0.9 && cubie.colors[Face.bottom] != Colors.yellow) return false;
      if (cubie.position.z > 0.9 && cubie.colors[Face.front] != Colors.green) return false;
      if (cubie.position.z < -0.9 && cubie.colors[Face.back] != Colors.blue) return false;
    }
    return true;
  }

  void _handleWin() {
    _history.clear();
    int currentTime = _stopwatch.elapsedMilliseconds;

    if (_isAutoSolving) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text("Đã giải xong trong $_timeStr!"), // Thông báo chung
        backgroundColor: Colors.teal,
      ));
      setState(() { _isAutoSolving = false; });
    } else {
      String msg = "Hoàn thành trong $_timeStr!";
      if (currentTime > 0) {
        if (_bestRecordMillis == -1 || currentTime < _bestRecordMillis) {
          _saveBestRecord(currentTime);
          msg += "\n🏆 KỶ LỤC MỚI! 🏆";
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(msg),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
      ));
    }
    _isAutoSolving = false;
  }

  // --- LOGIC XOAY ---
  void _rotateLayer(String axis, int layer, bool clockwise, String notation, {bool record = true})
  {
    double angle = (clockwise ? 90 : -90) * pi / 180.0;
    vector.Matrix3 rotationMat;
    if (axis == 'x') rotationMat = vector.Matrix3.rotationX(angle);
    else if (axis == 'y') rotationMat = vector.Matrix3.rotationY(angle);
    else rotationMat = vector.Matrix3.rotationZ(angle);

    for (var cubie in _cubies)
    {
      bool inLayer = false;
      if (axis == 'x' && (cubie.position.x - layer).abs() < 0.1) inLayer = true;
      if (axis == 'y' && (cubie.position.y - layer).abs() < 0.1) inLayer = true;
      if (axis == 'z' && (cubie.position.z - layer).abs() < 0.1) inLayer = true;

      if (inLayer)
      {
        cubie.position = rotationMat.transformed(cubie.position);
        cubie.position.x = cubie.position.x.roundToDouble();
        cubie.position.y = cubie.position.y.roundToDouble();
        cubie.position.z = cubie.position.z.roundToDouble();
        _rotateFaceColors(cubie, axis, clockwise);
      }
    }

    if (record) {
      _history.add(MoveStep(axis, layer, clockwise, notation));
    }

    _checkGameState();
    setState(() {});
  }

  void _rotateFaceColors(Cubie cubie, String axis, bool clockwise)
  {
    final old = Map<Face, Color>.from(cubie.colors);
    cubie.colors.clear();

    Face rotate(Face f)
    {
      if (axis == 'y') {
        if (f == Face.top || f == Face.bottom) return f;
        if (clockwise) {
          if (f == Face.front) return Face.left;
          if (f == Face.left) return Face.back;
          if (f == Face.back) return Face.right;
          if (f == Face.right) return Face.front;
        } else {
          if (f == Face.front) return Face.right;
          if (f == Face.right) return Face.back;
          if (f == Face.back) return Face.left;
          if (f == Face.left) return Face.front;
        }
      } else if (axis == 'x') {
        if (f == Face.left || f == Face.right) return f;
        if (!clockwise) {
          if (f == Face.front) return Face.bottom;
          if (f == Face.bottom) return Face.back;
          if (f == Face.back) return Face.top;
          if (f == Face.top) return Face.front;
        } else {
          if (f == Face.front) return Face.top;
          if (f == Face.top) return Face.back;
          if (f == Face.back) return Face.bottom;
          if (f == Face.bottom) return Face.front;
        }
      } else if (axis == 'z') {
        if (f == Face.front || f == Face.back) return f;
        if (!clockwise) {
          if (f == Face.top) return Face.left;
          if (f == Face.left) return Face.bottom;
          if (f == Face.bottom) return Face.right;
          if (f == Face.right) return Face.top;
        } else {
          if (f == Face.top) return Face.right;
          if (f == Face.right) return Face.bottom;
          if (f == Face.bottom) return Face.left;
          if (f == Face.left) return Face.top;
        }
      }
      return f;
    }

    old.forEach((face, color) {
      cubie.colors[rotate(face)] = color;
    });
  }

  // --- TỰ XÁO TRỘN ---
  void _scramble() async
  {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _isScrambling = true;
    });

    _initRubik();

    var rng = Random();
    List<String> moves = ["U", "D", "L", "R", "F", "B"];

    for (int i = 0; i < 20; i++)
    {
      String move = moves[rng.nextInt(moves.length)];
      bool clockwise = rng.nextBool();
      String notation = clockwise ? move : "$move'";

      _executeMoveFromNotation(notation, record: true);
      await Future.delayed(const Duration(milliseconds: 50));
    }

    setState(() {
      _isBusy = false;
      _isScrambling = false;
    });

    _checkGameState();
  }

  // --- LẤY TRẠNG THÁI MÀU ---
  String _getCubeStateString() {
    String getColorName(Color? c) {
      if (c == Colors.white) return "White";
      if (c == Colors.yellow) return "Yellow";
      if (c == Colors.red) return "Red";
      if (c == Colors.orange) return "Orange";
      if (c == Colors.green) return "Green";
      if (c == Colors.blue) return "Blue";
      return "Black";
    }

    List<String> getFaceColors(Face face) {
      List<Cubie> faceCubies = [];
      for (var cubie in _cubies) {
        bool onFace = false;
        if (face == Face.right && cubie.position.x > 0.9) onFace = true;
        if (face == Face.left && cubie.position.x < -0.9) onFace = true;
        if (face == Face.top && cubie.position.y < -0.9) onFace = true;
        if (face == Face.bottom && cubie.position.y > 0.9) onFace = true;
        if (face == Face.front && cubie.position.z > 0.9) onFace = true;
        if (face == Face.back && cubie.position.z < -0.9) onFace = true;

        if (onFace && cubie.colors.containsKey(face)) {
          faceCubies.add(cubie);
        }
      }

      faceCubies.sort((a, b) {
        double epsilon = 0.1;
        if (face == Face.top) {
          if ((a.position.z - b.position.z).abs() > epsilon) return a.position.z.compareTo(b.position.z);
          return a.position.x.compareTo(b.position.x);
        }
        if (face == Face.bottom) {
          if ((a.position.z - b.position.z).abs() > epsilon) return a.position.z.compareTo(b.position.z);
          return a.position.x.compareTo(b.position.x);
        }
        if (face == Face.front) {
          if ((a.position.y - b.position.y).abs() > epsilon) return a.position.y.compareTo(b.position.y);
          return a.position.x.compareTo(b.position.x);
        }
        if (face == Face.back) {
          if ((a.position.y - b.position.y).abs() > epsilon) return a.position.y.compareTo(b.position.y);
          return (-a.position.x).compareTo(-b.position.x);
        }
        if (face == Face.left) {
          if ((a.position.y - b.position.y).abs() > epsilon) return a.position.y.compareTo(b.position.y);
          return (-a.position.z).compareTo(-b.position.z);
        }
        if (face == Face.right) {
          if ((a.position.y - b.position.y).abs() > epsilon) return a.position.y.compareTo(b.position.y);
          return a.position.z.compareTo(b.position.z);
        }
        return 0;
      });

      return faceCubies.map((c) => getColorName(c.colors[face])).toList();
    }

    String state = "";
    state += "UP: ${getFaceColors(Face.top).join(", ")}\n";
    state += "DOWN: ${getFaceColors(Face.bottom).join(", ")}\n";
    state += "FRONT: ${getFaceColors(Face.front).join(", ")}\n";
    state += "BACK: ${getFaceColors(Face.back).join(", ")}\n";
    state += "LEFT: ${getFaceColors(Face.left).join(", ")}\n";
    state += "RIGHT: ${getFaceColors(Face.right).join(", ")}";
    return state;
  }

  // --- GIẢI PHÁP FALLBACK: TUA NGƯỢC THỜI GIAN ---
  void _solveByReversingHistory() async {
    if (_history.isEmpty) return;

    setState(() {
      _isThinking = false;
      _isAutoSolving = true; // Đảm bảo trạng thái đang giải
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
      content: Text("AI đã bó tay! đang dunng mưu hèn kế bẩn..."),
      backgroundColor: Colors.orangeAccent,
      duration: Duration(seconds: 2),
    ));

    // Lấy danh sách đảo ngược của lịch sử
    List<MoveStep> reverseSteps = _history.reversed.toList();

    for (var step in reverseSteps) {
      if (!_isAutoSolving) break;

      // Thực hiện xoay ngược lại: truyền !step.clockwise
      // record: false để KHÔNG ghi lại vào lịch sử (vì ta đang xóa lịch sử)
      _rotateLayer(step.axis, step.layer, !step.clockwise, "Undo", record: false);

      await Future.delayed(const Duration(milliseconds: 100)); // Tua nhanh
    }

    _stopwatch.stop();
    // Sau khi tua xong, xóa sạch lịch sử
    _history.clear();
    _handleWin();

  }

  // --- GIẢI BẰNG GEMINI AI (STATE BASED + FALLBACK) ---
  void _solveWithGemini({int retryCount = 0}) async
  {
    if (retryCount == 0 && _isBusy) return;

    // --- ĐIỀU KIỆN FALLBACK ---
    // Nếu thử quá 10 lần mà chưa xong -> Dùng biện pháp mạnh (Tua ngược)
    if (retryCount > 1) {
      _solveByReversingHistory();
      return;
    }

    if (_geminiModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Chưa kết nối Gemini!")));
      return;
    }

    if (_checkWin()) {
      _handleWin();
      return;
    }

    setState(() {
      _isBusy = true;
      _isThinking = true;
      _isAutoSolving = true;
    });
    _stopTimer();

    try {
      String cubeState = _getCubeStateString();
      print("Gemini Attempt #$retryCount");

      final prompt = """
      You are a Rubik's Cube solving engine.
      Here is the CURRENT COLOR STATE of the cube:
      $cubeState
      
      Instructions:
      1. Interpret this configuration.
      2. Provide a sequence of moves to solve it.
      3. Use standard notation: U, D, L, R, F, B and their inverses (').
      4. Output ONLY the moves separated by spaces.
      5. Try to find a solution under 20 moves.
      """;

      final content = [Content.text(prompt)];
      final response = await _geminiModel!.generateContent(content);
      String? result = response.text;

      setState(() { _isThinking = false; });

      if (result != null && result.isNotEmpty) {
        print("Gemini Response: $result");

        String cleanResult = result.replaceAll(RegExp(r"[^UDLRFB2'\s]"), '');
        List<String> moves = cleanResult.trim().split(RegExp(r'\s+'));

        if (moves.isEmpty || (moves.length == 1 && moves[0] == "")) {
          // Nếu AI trả về rỗng, thử lại
          throw Exception("AI trả về rỗng.");
        }

        if (retryCount == 0) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gemini đang giải...")));
        } else {
          // Thông báo đang thử lại
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Đang thử lại (Lần ${retryCount})..."),
            duration: const Duration(milliseconds: 500),
          ));
        }

        for (String move in moves) {
          if (!_isAutoSolving) break;

          String normalizedMove = move.toUpperCase();
          if (normalizedMove.isEmpty) continue;

          if (normalizedMove.contains("2")) {
            String base = normalizedMove.replaceAll("2", "");
            _executeMoveFromNotation(base, record: true);
            await Future.delayed(const Duration(milliseconds: 150));
            _executeMoveFromNotation(base, record: true);
          } else {
            _executeMoveFromNotation(normalizedMove, record: true);
          }
          await Future.delayed(const Duration(milliseconds: 300));
        }

        // Kiểm tra sau khi chạy xong chuỗi lệnh
        if (_checkWin()) {
          _handleWin();
        } else {

          // Chưa xong -> Đệ quy thử lại
          await Future.delayed(const Duration(milliseconds: 500));
          _solveWithGemini(retryCount: retryCount + 1);
        }

      } else {
        throw Exception("Gemini không phản hồi.");
      }
    } catch (e) {
      print("Lỗi: $e");
      await Future.delayed(const Duration(seconds: 1));
      // Lỗi thì cũng thử lại luôn (tính vào retryCount)
      _solveWithGemini(retryCount: retryCount + 1);
    }
  }

  void _executeMoveFromNotation(String notation, {bool record = true}) {
    bool cw = !notation.contains("'");
    String char = notation.replaceAll("'", "").trim();

    if (char == "U") _rotateLayer('y', -1, cw, notation, record: record);
    if (char == "D") _rotateLayer('y', 1, cw, notation, record: record);
    if (char == "L") _rotateLayer('x', -1, cw, notation, record: record);
    if (char == "R") _rotateLayer('x', 1, cw, notation, record: record);
    if (char == "F") _rotateLayer('z', 1, cw, notation, record: record);
    if (char == "B") _rotateLayer('z', -1, cw, notation, record: record);
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      backgroundColor: Colors.grey[900],
      appBar: AppBar(
        title: const Text("Rubik Master AI"),
        backgroundColor: Colors.transparent, elevation: 0,
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _isBusy ? null : _initRubik)],
      ),
      body: GestureDetector(
        onPanUpdate: (details)
        {
          setState(()
          {
            _rx += details.delta.dx * 0.01;
            _ry += details.delta.dy * 0.01;
          });
        },
        child: Stack(
          children: [
            Container(
              color: Colors.transparent,
              width: double.infinity,
              height: double.infinity,
              child: CustomPaint(
                painter: RubikPainter(
                  cubies: _cubies,
                  rx: _ry,
                  ry: _rx,
                ),
              ),
            ),

            // HUD
            Positioned(
              top: 10, left: 0, right: 0,
              child: Column(
                children: [
                  Text(
                      _timeStr,
                      style: TextStyle(
                          color: _stopwatch.isRunning ? Colors.white : Colors.greenAccent,
                          fontSize: 45, fontWeight: FontWeight.bold,
                          shadows: [Shadow(blurRadius: 10, color: Colors.black)]
                      )
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: Colors.black45,
                        borderRadius: BorderRadius.circular(10)
                    ),
                    child: Text(
                        "Kỷ lục: ${_formatMillis(_bestRecordMillis)}",
                        style: const TextStyle(color: Colors.amber, fontSize: 16)
                    ),
                  ),
                ],
              ),
            ),

            // Loading Overlay
            if (_isThinking || _isScrambling)
              Container(
                color: Colors.black54,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(color: Colors.cyanAccent),
                      const SizedBox(height: 15),
                      Text(
                        _isScrambling ? "Đang xáo trộn..." : "Gemini đang suy nghĩ...",
                        style: const TextStyle(color: Colors.white, fontSize: 16),
                      )
                    ],
                  ),
                ),
              )
          ],
        ),
      ),
      bottomNavigationBar: _buildControls(),
    );
  }

  Widget _buildControls()
  {
    return Container(
      color: Colors.black87,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ElevatedButton.icon(
                onPressed: _isBusy ? null : _scramble,
                icon: const Icon(Icons.shuffle),
                label: const Text("Tự Xáo"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.deepOrange),
              ),
              ElevatedButton.icon(
                onPressed: (_isBusy || _history.isEmpty) ? null : () => _solveByReversingHistory() ,
                //onPressed: (_isBusy || _history.isEmpty) ? null : () =>  _solveWithGemini(retryCount: 0),
                icon: const Icon(Icons.psychology),
                label: const Text("Gemini Giải"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
              ),
            ],
          ),
          const Divider(color: Colors.white24),
          _buildRowPair("U (Trên)", 'y', -1, "D (Dưới)", 'y', 1),
          const SizedBox(height: 5),
          _buildRowPair("L (Trái)", 'x', -1, "R (Phải)", 'x', 1),
          const SizedBox(height: 5),
          _buildRowPair("F (Trước)", 'z', 1, "B (Sau)", 'z', -1),
        ],
      ),
    );
  }

  Widget _buildRowPair(String label1, String axis1, int layer1, String label2, String axis2, int layer2)
  {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _btn(label1.split(' ')[0], axis1, layer1, true),
        const SizedBox(width: 4),
        _btn("${label1.split(' ')[0]}'", axis1, layer1, false),
        const SizedBox(width: 30),
        _btn(label2.split(' ')[0], axis2, layer2, true),
        const SizedBox(width: 4),
        _btn("${label2.split(' ')[0]}'", axis2, layer2, false),
      ],
    );
  }

  Widget _btn(String lbl, String axis, int layer, bool clockwise)
  {
    return SizedBox(
      width: 50,
      height: 40,
      child: ElevatedButton(
        onPressed: _isBusy ? null : () {
          String rawLabel = lbl.replaceAll(RegExp(r'[()]'), '').split(' ')[0];
          _executeMoveFromNotation(rawLabel, record: true);
        },
        child: Text(lbl, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: clockwise ? Colors.blueGrey[700] : Colors.orange[800],
          foregroundColor: Colors.white,
          padding: EdgeInsets.zero,
        ),
      ),
    );
  }
}

// ==========================================================
// 3. ENGINE VẼ 3D
// ==========================================================
class RubikPainter extends CustomPainter
{
  final List<Cubie> cubies;
  final double rx;
  final double ry;

  RubikPainter({required this.cubies, required this.rx, required this.ry});

  @override
  void paint(Canvas canvas, Size size)
  {
    canvas.translate(size.width / 2, size.height / 2);
    List<DrawFace> facesToDraw = [];

    final rotX = vector.Matrix3.rotationX(rx);
    final rotY = vector.Matrix3.rotationY(ry);

    double blockSize = 40.0;
    double gap = 2.0;
    double totalScale = 1.0;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    for (var cubie in cubies)
    {
      double s = blockSize / 2;
      List<vector.Vector3> vertices = [
        vector.Vector3(-s, -s, -s),
        vector.Vector3(s, -s, -s),
        vector.Vector3(s, s, -s),
        vector.Vector3(-s, s, -s),
        vector.Vector3(-s, -s, s),
        vector.Vector3(s, -s, s),
        vector.Vector3(s, s, s),
        vector.Vector3(-s, s, s),
      ];

      List<vector.Vector3> transformedVertices = vertices.map((v) {
        vector.Vector3 worldPos = v + (cubie.position * (blockSize + gap));
        return rotX.transformed(rotY.transformed(worldPos));
      }).toList();

      void addFace(Face faceType, int i0, int i1, int i2, int i3)
      {
        Color c = cubie.colors[faceType] ?? Colors.black;
        bool isSticker = cubie.colors.containsKey(faceType);
        String? label;

        if (isSticker && cubie.position.length2 < 1.1) {
          if (faceType == Face.front && cubie.position.z > 0.9) label = "F";
          else if (faceType == Face.back && cubie.position.z < -0.9) label = "B";
          else if (faceType == Face.right && cubie.position.x > 0.9) label = "R";
          else if (faceType == Face.left && cubie.position.x < -0.9) label = "L";
          else if (faceType == Face.top && cubie.position.y < -0.9) label = "U";
          else if (faceType == Face.bottom && cubie.position.y > 0.9) label = "D";
        }

        double zAvg = (transformedVertices[i0].z + transformedVertices[i1].z +
            transformedVertices[i2].z + transformedVertices[i3].z) / 4;

        List<Offset> points2D = [i0, i1, i2, i3].map((i) {
          double perspective = 1.0 + (transformedVertices[i].z * 0.003);
          return Offset(
              transformedVertices[i].x * totalScale * perspective,
              transformedVertices[i].y * totalScale * perspective
          );
        }).toList();

        facesToDraw.add(DrawFace(
          points: points2D,
          zDepth: zAvg,
          color: c,
          isSticker: isSticker,
          label: label,
        ));
      }

      addFace(Face.front, 4, 5, 6, 7);
      addFace(Face.back, 1, 0, 3, 2);
      addFace(Face.right, 5, 1, 2, 6);
      addFace(Face.left, 0, 4, 7, 3);
      addFace(Face.top, 0, 1, 5, 4);
      addFace(Face.bottom, 7, 6, 2, 3);
    }

    facesToDraw.sort((a, b) => a.zDepth.compareTo(b.zDepth));

    Paint paintFill = Paint()..style = PaintingStyle.fill;
    Paint paintStroke = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.black
      ..strokeWidth = 2.0
      ..strokeJoin = StrokeJoin.round;

    for (var face in facesToDraw)
    {
      Path path = Path();
      path.moveTo(face.points[0].dx, face.points[0].dy);
      path.lineTo(face.points[1].dx, face.points[1].dy);
      path.lineTo(face.points[2].dx, face.points[2].dy);
      path.lineTo(face.points[3].dx, face.points[3].dy);
      path.close();

      paintFill.color = Colors.black;
      canvas.drawPath(path, paintFill);

      if (face.isSticker)
      {
        paintFill.color = face.color;
        canvas.drawPath(path, paintFill);
      }
      canvas.drawPath(path, paintStroke);

      if (face.label != null)
      {
        textPainter.text = TextSpan(
          text: face.label,
          style: const TextStyle(
            color: Colors.black,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        );
        textPainter.layout();

        double centerX = (face.points[0].dx + face.points[2].dx) / 2;
        double centerY = (face.points[0].dy + face.points[2].dy) / 2;

        textPainter.paint(canvas, Offset(centerX - textPainter.width / 2, centerY - textPainter.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}