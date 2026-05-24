import 'package:flutter/material.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(SecureNotesApp());

class SecureNotesApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SecureNotes',
      home: LoginScreen(),
    );
  }
}

// ==========================================
// LAYAR 1: LOGIN DENGAN HASHING PIN
// ==========================================
class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _pinController = TextEditingController();
  // Dummy PIN yang tersimpan adalah "1234" yang sudah di-hash SHA-256
  // (Dalam aplikasi nyata, ini disimpan saat registrasi)
  final String _storedHashedPin = "03ac674216f3e15c761ee1a5e255f067953623c8b388b4459e13f978d7c846f4"; 
  int _failedAttempts = 0;

  void _login() {
    if (_failedAttempts >= 3) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Akun terkunci sementara!')));
      return;
    }

    // Mekanisme Keamanan 1: Hashing PIN Input (SHA-256)
    var bytes = utf8.encode(_pinController.text);
    var hashedInput = sha256.convert(bytes).toString();

    if (hashedInput == _storedHashedPin) {
      _failedAttempts = 0;
      Navigator.push(context, MaterialPageRoute(builder: (context) => NotesScreen()));
    } else {
      setState(() { _failedAttempts++; });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PIN Salah! Percobaan sisa: ${3 - _failedAttempts}'))
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Secure Login")),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: _pinController,
              decoration: InputDecoration(labelText: "Masukkan 4 Digit PIN"),
              obscureText: true,
              keyboardType: TextInputType.number,
            ),
            SizedBox(height: 20),
            ElevatedButton(onPressed: _login, child: Text("Login")),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// LAYAR 2: CATATAN DENGAN ENKRIPSI AES
// ==========================================
class NotesScreen extends StatefulWidget {
  @override
  _NotesScreenState createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _noteController = TextEditingController();
  String _displayText = "Belum ada catatan.";
  String _cipherTextLabel = "";

  // Key AES 32 bytes dan IV 16 bytes (Dummy untuk keperluan praktikum)
  final key = enc.Key.fromUtf8('my32lengthsupersecretnooneknows1');
  final iv = enc.IV.fromLength(16);

  // Mekanisme Keamanan 2: Enkripsi Catatan
  Future<void> _saveNote() async {
    final encrypter = enc.Encrypter(enc.AES(key));
    final encrypted = encrypter.encrypt(_noteController.text, iv: iv);
    
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('secure_note', encrypted.base64); // Simpan Ciphertext

    setState(() {
      _cipherTextLabel = "Tersimpan di database sebagai:\n${encrypted.base64}";
      _noteController.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Catatan dienkripsi dan disimpan!')));
  }

  Future<void> _loadNote() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? encryptedData = prefs.getString('secure_note');

    if (encryptedData != null) {
      final encrypter = enc.Encrypter(enc.AES(key));
      final decrypted = encrypter.decrypt64(encryptedData, iv: iv); // Dekripsi saat dibaca
      setState(() {
        _displayText = decrypted;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Catatan Rahasia")),
      body: Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: _noteController,
              decoration: InputDecoration(labelText: "Tulis rahasia di sini..."),
            ),
            SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(onPressed: _saveNote, child: Text("Enkripsi & Simpan")),
                ElevatedButton(onPressed: _loadNote, child: Text("Baca Data")),
              ],
            ),
            SizedBox(height: 20),
            Text("Data Asli (Dekripsi):", style: TextStyle(fontWeight: FontWeight.bold)),
            Text(_displayText),
            SizedBox(height: 20),
            Text("Bukti Tersimpan (Ciphertext):", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
            Text(_cipherTextLabel),
          ],
        ),
      ),
    );
  }
}