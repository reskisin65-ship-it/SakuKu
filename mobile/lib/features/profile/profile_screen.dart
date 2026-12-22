import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/config/api_config.dart';
import '../auth/data/auth_controller.dart';
import '../wallet/data/wallet_format.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.auth});

  final AuthController auth;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final _name = TextEditingController(text: widget.auth.user?.name);
  late String _currency = activeCurrency;
  final _oldPassword = TextEditingController();
  final _newPassword = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _oldPassword.dispose();
    _newPassword.dispose();
    super.dispose();
  }

  void _show(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // Foto Google berupa link lengkap, foto unggahan berada di server kita
  ImageProvider? get _photo {
    final url = widget.auth.user?.photoUrl;
    if (url == null) return null;
    final full = url.startsWith('http') ? url : '/$url';
    return NetworkImage(
      Uri.parse(ApiConfig.baseUrl).resolve(full).toString(),
    );
  }

  Future<void> _pickPhoto() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 800,
      imageQuality: 80,
    );
    if (file == null) return;
    final error = await widget.auth.updatePhoto(file.path);
    if (mounted) setState(() {});
    _show(error ?? 'Foto berhasil disimpan.');
  }

  Future<void> _saveProfile() async {
    final name = _name.text.trim();
    if (name.isEmpty) return _show('Nama tidak boleh kosong.');
    final error = await widget.auth.updateName(name, _currency);
    _show(error ?? 'Profil berhasil disimpan.');
  }

  Future<void> _savePassword() async {
    if (_oldPassword.text.isEmpty || _newPassword.text.length < 8) {
      return _show('Isi sandi lama, dan sandi baru minimal 8 karakter.');
    }
    final error = await widget.auth.changePassword(
      _oldPassword.text,
      _newPassword.text,
    );
    if (error == null && mounted) {
      _oldPassword.clear();
      _newPassword.clear();
    }
    _show(error ?? 'Kata sandi berhasil diganti.');
  }

  @override
  Widget build(BuildContext context) {
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: GestureDetector(
              onTap: _pickPhoto,
              child: CircleAvatar(
                radius: 48,
                backgroundImage: photo,
                child: photo == null
                    ? const Icon(Icons.person, size: 48)
                    : null,
              ),
            ),
          ),
          TextButton(onPressed: _pickPhoto, child: const Text('Ganti foto')),
          TextField(
            controller: _name,
            maxLength: 100,
            decoration: const InputDecoration(labelText: 'Nama'),
          ),
          DropdownButtonFormField<String>(
            initialValue: _currency,
            decoration: const InputDecoration(labelText: 'Mata uang'),
            items: [
              for (final code in currencySymbols.keys)
                DropdownMenuItem(value: code, child: Text(code)),
            ],
            onChanged: (value) => _currency = value!,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saveProfile,
            child: const Text('Simpan profil'),
          ),
          const SizedBox(height: 32),
          if (widget.auth.hasPassword) ...[
            TextField(
              controller: _oldPassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Sandi lama'),
            ),
            TextField(
              controller: _newPassword,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Sandi baru'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _savePassword,
              child: const Text('Ganti kata sandi'),
            ),
          ] else
            const Text('Akun Google: kata sandi diatur lewat Google.'),
        ],
      ),
    );
  }
}