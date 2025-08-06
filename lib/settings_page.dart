import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _user = FirebaseAuth.instance.currentUser;
  final _firestore = FirebaseFirestore.instance;

  String _selectedLanguage = "English";
  String _selectedLocation = "USA";
  String _displayName = "";

  final TextEditingController _nameController = TextEditingController();

  File? _profileImage;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _loadUserSettings();
  }

  Future<void> _loadUserSettings() async {
    if (_user == null) return;
    final doc = await _firestore.collection('users').doc(_user.uid).get();
    if (doc.exists) {
      final data = doc.data()!;
      setState(() {
        _displayName = data['displayName'] ?? "User Name";
        _selectedLanguage = data['language'] ?? "English";
        _selectedLocation = data['location'] ?? "USA";
        _nameController.text = _displayName;
        // 프로필 사진 로딩: 예) Firebase Storage URL 등으로 할 경우 여기에 넣기
        // 만약 로컬 파일만 사용한다면 이 부분은 비워둬도 됨
      });
    }
  }

  Future<void> _pickImage() async {
    final XFile? pickedFile =
        await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = File(pickedFile.path);
      });
      // TODO: 선택한 이미지를 Firebase Storage에 업로드하고 URL을 Firestore에 저장하는 기능 추가 가능
    }
  }

  Future<void> _saveUserSettings() async {
    if (_user == null) return;
    await _firestore.collection('users').doc(_user.uid).set({
      'displayName': _nameController.text.trim(),
      'language': _selectedLanguage,
      'location': _selectedLocation,
      // 프로필 사진 URL도 저장하려면 여기 추가
    }, SetOptions(merge: true));

    setState(() {
      _displayName = _nameController.text.trim();
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Changes saved")),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Color(0xFF0C2461), // darkBlue
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const themeYellow = Color(0xFFFCBF02);
    const darkBlue = Color(0xFF0C2461);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: darkBlue),
        title: const Text(
          "Edit Profile",
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: darkBlue,
          ),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const SizedBox(height: 10),
          Center(
            child: GestureDetector(
              onTap: _pickImage,
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.grey.shade200,
                    backgroundImage: _profileImage != null
                        ? FileImage(_profileImage!) as ImageProvider
                        : const AssetImage('assets/profile_pic.png'),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 4,
                    child: CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.teal,
                      child: const Icon(Icons.camera_alt,
                          color: Colors.white, size: 20),
                    ),
                  )
                ],
              ),
            ),
          ),
          const SizedBox(height: 40),
          _buildInputLabel("Username"),
          const SizedBox(height: 6),
          TextField(
            controller: _nameController,
            decoration: const InputDecoration(
              hintText: "Enter display name",
              border: UnderlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
          ),
          const SizedBox(height: 20),
          _buildInputLabel("Email"),
          const SizedBox(height: 6),
          Text(
            _user?.email ?? "",
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          _buildInputLabel("Select Language"),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _selectedLanguage,
            decoration: const InputDecoration(
              border: UnderlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            items: const [
              DropdownMenuItem(value: "English", child: Text("English")),
              DropdownMenuItem(value: "Korean", child: Text("Korean (will be updated)")),
            ],
            onChanged: (value) {
              setState(() {
                _selectedLanguage = value!;
              });
            },
          ),
          const SizedBox(height: 20),
          _buildInputLabel("Select Location"),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            value: _selectedLocation,
            decoration: const InputDecoration(
              border: UnderlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            ),
            items: const [
              DropdownMenuItem(value: "USA", child: Text("USA")),
              DropdownMenuItem(value: "South Korea", child: Text("South Korea")),
              DropdownMenuItem(value: "Germany", child: Text("Germany")),
            ],
            onChanged: (value) {
              setState(() {
                _selectedLocation = value!;
              });
            },
          ),
          const SizedBox(height: 30),
          Center(
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: themeYellow,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onPressed: _saveUserSettings,
              child: const Text("Save Changes", style: TextStyle(fontSize: 16)),
            ),
          ),
        ],
      ),
    );
  }
}
