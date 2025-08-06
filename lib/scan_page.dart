import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:AIAPIS/constants.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  File? _imageFile;
  bool _loading = false;

  String _infection = "Unknown";
  double _accuracy = 0.0;
  String _description = "";

  int _todayTotal = 0;
  int _todayInfected = 0;

  @override
  void initState() {
    super.initState();
    _fetchTodayDiagnoses();
  }

  Future<void> _fetchTodayDiagnoses() async {
    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final snapshot = await FirebaseFirestore.instance
        .collection('diagnoses')
        .where('timestamp', isGreaterThanOrEqualTo: startOfDay)
        .where('timestamp', isLessThan: endOfDay)
        .get();

    int total = snapshot.docs.length;
    int infected = snapshot.docs
        .where((doc) =>
            (doc.data()['infection'] ?? '').toString().toLowerCase() == 'yes')
        .length;

    setState(() {
      _todayTotal = total;
      _todayInfected = infected;
    });
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source);
    if (picked != null) {
      setState(() => _imageFile = File(picked.path));
      await _uploadImage(_imageFile!);
    }
  }

  Future<void> _uploadImage(File image) async {
    setState(() {
      _loading = true;
      _infection = "Unknown";
      _accuracy = 0.0;
      _description = "";
    });
    print("업로드");
    final bytes = await image.readAsBytes();
    final base64Image = "data:image/jpeg;base64,${base64Encode(bytes)}";
    final url = Uri.parse(
        "https://fastapi-app-891222453422.us-central1.run.app/classify-bee");

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"image": base64Image}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _infection = data["infection"] ?? "Unknown";
          _accuracy = (data["accuracy"] ?? 0.0).toDouble();
          _description = data["description"] ?? "";
        });

        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          await FirebaseFirestore.instance.collection('diagnoses').add({
            'userId': user.uid,
            'infection': _infection,
            'accuracy': _accuracy,
            'timestamp': Timestamp.now(),
          });
          await _fetchTodayDiagnoses();
        }
      } else {
        setState(() => _description = "Failed: ${response.body}");
      }
    } catch (e) {
      setState(() => _description = "Error: $e");
      print("🔥 예외 발생: $e");
    }

    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Scan Photo",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 20,
            color: darkBlue,
          ),
        ),
        centerTitle: true,
        iconTheme: const IconThemeData(color: darkBlue),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            const Text(
              "Check for mites",
              style: TextStyle(fontSize: 16, color: darkBlue),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: Center(
                child: _imageFile != null
                    ? Image.file(_imageFile!,
                        width: 250, height: 250, fit: BoxFit.cover)
                    : const Icon(Icons.image, size: 100, color: Colors.grey),
              ),
            ),
            if (_loading) const CircularProgressIndicator(),
            if (!_loading && _infection != "Unknown")
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Column(
                  children: [
                    Text("Infection: $_infection",
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    Text("Accuracy: ${(_accuracy * 100).toStringAsFixed(2)}%",
                        style: const TextStyle(fontSize: 16)),
                    if (_description.isNotEmpty)
                      Text(_description,
                          style: const TextStyle(fontSize: 14),
                          textAlign: TextAlign.center),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.camera),
                    icon: const Icon(Icons.camera_alt),
                    label: const Text("Camera"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeYellow,
                      foregroundColor: Colors.black,
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => _pickImage(ImageSource.gallery),
                    icon: const Icon(Icons.image),
                    label: const Text("Gallery"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeYellow,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                "Today's Diagnoses: $_todayTotal images | $_todayInfected infected",
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: darkBlue),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
