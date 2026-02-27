import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:intl/intl.dart';
import 'dart:math';

void main() => runApp(const SmartNoteApp());

// --- 1. MODEL & JSON (Thêm thuộc tính Color) ---
class Note {
  String id;
  String title;
  String content;
  DateTime timestamp;
  int colorValue; // Lưu giá trị màu sắc dưới dạng số nguyên

  Note({
    required this.id, 
    required this.title, 
    required this.content, 
    required this.timestamp,
    required this.colorValue,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 
    'title': title, 
    'content': content, 
    'timestamp': timestamp.toIso8601String(),
    'colorValue': colorValue,
  };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'], 
    title: json['title'], 
    content: json['content'],
    timestamp: DateTime.parse(json['timestamp']),
    colorValue: json['colorValue'] ?? Colors.white.value,
  );
}

class SmartNoteApp extends StatelessWidget {
  const SmartNoteApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.blue),
      home: const NoteListScreen(),
    );
  }
}

// --- 2. MÀN HÌNH CHÍNH ---
class NoteListScreen extends StatefulWidget {
  const NoteListScreen({super.key});
  @override
  State<NoteListScreen> createState() => _NoteListScreenState();
}

class _NoteListScreenState extends State<NoteListScreen> {
  List<Note> _allNotes = [];
  List<Note> _foundNotes = [];
  bool _isLoading = true;
  final TextEditingController _searchController = TextEditingController();

  // Danh sách các màu Pastel nhẹ nhàng
  final List<Color> _noteColors = [
    const Color(0xFFFFF9C4), // Vàng nhạt
    const Color(0xFFFFCCBC), // Cam nhạt
    const Color(0xFFC8E6C9), // Xanh lá nhạt
    const Color(0xFFB3E5FC), // Xanh dương nhạt
    const Color(0xFFF8BBD0), // Hồng nhạt
    const Color(0xFFE1BEE7), // Tím nhạt
    const Color(0xFFD7CCC8), // Nâu nhạt
  ];

  @override
  void initState() {
    super.initState();
    _loadFromHardware();
    _searchController.addListener(_runFilter);
  }

  Future<void> _loadFromHardware() async {
    final prefs = await SharedPreferences.getInstance();
    final String? data = prefs.getString('smart_notes_v2');
    if (data != null) {
      final List decoded = jsonDecode(data);
      _allNotes = decoded.map((item) => Note.fromJson(item)).toList();
      _allNotes.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    }
    setState(() { _foundNotes = _allNotes; _isLoading = false; });
  }

  void _runFilter() {
    setState(() {
      _foundNotes = _allNotes
          .where((n) => n.title.toLowerCase().contains(_searchController.text.toLowerCase()))
          .toList();
    });
  }

  Future<void> _saveToHardware() async {
    final prefs = await SharedPreferences.getInstance();
    final String encoded = jsonEncode(_allNotes.map((n) => n.toJson()).toList());
    await prefs.setString('smart_notes_v2', encoded);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text("Smart Note - Nguyễn Văn Hieu - SV2351160520", 
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: "Tìm kiếm tiêu đề...", 
                    prefixIcon: const Icon(Icons.search),
                    filled: true, fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                  ),
                ),
              ),
              Expanded(
                child: _foundNotes.isEmpty 
                ? const Center(child: Text("Bạn chưa có ghi chú nào", style: TextStyle(color: Colors.grey)))
                : MasonryGridView.count(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    itemCount: _foundNotes.length,
                    itemBuilder: (context, index) => _buildNoteCard(_foundNotes[index]),
                  ),
              ),
            ],
          ),
      floatingActionButton: FloatingActionButton.large(
        onPressed: () => _navigateToEdit(null),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildNoteCard(Note note) {
    String time = DateFormat('dd/MM/yyyy HH:mm').format(note.timestamp);
    return Dismissible(
      key: Key(note.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (dir) => _confirmDelete(),
      onDismissed: (dir) {
        setState(() { _allNotes.removeWhere((n) => n.id == note.id); _runFilter(); });
        _saveToHardware();
      },
      background: Container(
        decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(20)),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      child: Card(
        color: Color(note.colorValue), // Hiển thị màu đã lưu
        elevation: 0, // Đổ bóng nhẹ hoặc không để tôn màu Pastel
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.black.withValues(alpha: 0.05), width: 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _navigateToEdit(note),
          child: Padding(
            padding: const EdgeInsets.all(20), // Padding rộng cho thẻ to ra
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(note.title, 
                  maxLines: 1, overflow: TextOverflow.ellipsis, 
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19)),
                const SizedBox(height: 12),
                Text(note.content, 
                  maxLines: 5, // Tăng lên 5 dòng cho to thẻ
                  overflow: TextOverflow.ellipsis, 
                  style: const TextStyle(color: Colors.black87, fontSize: 15, height: 1.5)),
                const SizedBox(height: 15),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Text(time, style: const TextStyle(fontSize: 10, color: Colors.black54)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToEdit(Note? note) async {
    final result = await Navigator.push(context, MaterialPageRoute(builder: (c) => EditNoteScreen(note: note)));
    if (result != null && result is Note) {
      setState(() {
        final i = _allNotes.indexWhere((n) => n.id == result.id);
        if (i != -1) {
          _allNotes[i] = result;
        } else {
          // Gán màu ngẫu nhiên khi tạo mới
          result.colorValue = _noteColors[Random().nextInt(_noteColors.length)].value;
          _allNotes.insert(0, result);
        }
        _runFilter();
      });
      _saveToHardware();
    }
  }

  Future<bool?> _confirmDelete() {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Xóa ghi chú?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text("Hủy")),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text("Xóa")),
        ],
      ),
    );
  }
}

// --- 3. MÀN HÌNH SOẠN THẢO ---
class EditNoteScreen extends StatefulWidget {
  final Note? note;
  const EditNoteScreen({super.key, this.note});
  @override
  State<EditNoteScreen> createState() => _EditNoteScreenState();
}

class _EditNoteScreenState extends State<EditNoteScreen> {
  late TextEditingController _t, _c;

  @override
  void initState() {
    super.initState();
    _t = TextEditingController(text: widget.note?.title ?? "");
    _c = TextEditingController(text: widget.note?.content ?? "");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.close, size: 28), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: const Icon(Icons.check, color: Colors.green, size: 30),
            onPressed: () {
              if (_t.text.isEmpty && _c.text.isEmpty) {
                Navigator.pop(context);
              } else {
                Navigator.pop(context, Note(
                  id: widget.note?.id ?? DateTime.now().toString(),
                  title: _t.text,
                  content: _c.text,
                  timestamp: DateTime.now(),
                  colorValue: widget.note?.colorValue ?? Colors.white.value,
                ));
              }
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            TextField(controller: _t, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 26), decoration: const InputDecoration(hintText: "Tiêu đề", border: InputBorder.none)),
            const Divider(height: 40),
            Expanded(child: TextField(controller: _c, maxLines: null, style: const TextStyle(fontSize: 19, height: 1.6), decoration: const InputDecoration(hintText: "Nội dung...", border: InputBorder.none))),
          ],
        ),
      ),
    );
  }
}