import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:path_provider/path_provider.dart';
import '../main.dart'; // MainScreen

class OnboardingScreen extends StatefulWidget {
  final String savedLanguage;
  const OnboardingScreen({super.key, required this.savedLanguage});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _storeNameController = TextEditingController();
  final TextEditingController _ownerNameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  String? _storeLogoPath;
  bool _isLoading = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickLogo() async {
    final XFile? pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      final appDir = await getApplicationDocumentsDirectory();
      final fileName = 'store_logo.png';
      final savedPath = '${appDir.path}/$fileName';
      await File(pickedFile.path).copy(savedPath);
      setState(() {
        _storeLogoPath = savedPath;
      });
    }
  }

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('store_name', _storeNameController.text.trim());
    await prefs.setString('owner_name', _ownerNameController.text.trim());
    await prefs.setString('store_phone', _phoneController.text.trim());
    await prefs.setString('store_address', _addressController.text.trim());
    if (_storeLogoPath != null) {
      await prefs.setString('store_logo_path', _storeLogoPath!);
    }

    // Navigate to main app
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => MainScreen(savedLanguage: widget.savedLanguage),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.savedLanguage == 'en' ? 'Welcome to StoreMate' : 'Maligayang pagdating sa StoreMate'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.storefront, size: 80, color: Colors.green),
              const SizedBox(height: 16),
              Text(
                widget.savedLanguage == 'en'
                    ? 'Let\'s set up your store'
                    : 'I-set up ang iyong tindahan',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              // Store Logo
              GestureDetector(
                onTap: _pickLogo,
                child: Container(
                  height: 100,
                  width: 100,
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[300]!),
                  ),
                  child: _storeLogoPath != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(File(_storeLogoPath!), fit: BoxFit.cover),
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey[600]),
                            const SizedBox(height: 4),
                            Text(
                              widget.savedLanguage == 'en' ? 'Add Logo (Optional)' : 'Magdagdag ng Logo (Opsyonal)',
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _storeNameController,
                decoration: InputDecoration(
                  labelText: widget.savedLanguage == 'en' ? 'Store Name *' : 'Pangalan ng Tindahan *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? (widget.savedLanguage == 'en' ? 'Please enter store name' : 'Pakilagay ang pangalan ng tindahan')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ownerNameController,
                decoration: InputDecoration(
                  labelText: widget.savedLanguage == 'en' ? 'Owner Name *' : 'Pangalan ng May-ari *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? (widget.savedLanguage == 'en' ? 'Please enter owner name' : 'Pakilagay ang pangalan ng may-ari')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: widget.savedLanguage == 'en' ? 'Contact Number *' : 'Numero ng Telepono *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                keyboardType: TextInputType.phone,
                validator: (value) => value == null || value.trim().isEmpty
                    ? (widget.savedLanguage == 'en' ? 'Please enter contact number' : 'Pakilagay ang numero ng telepono')
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: widget.savedLanguage == 'en' ? 'Store Address *' : 'Address ng Tindahan *',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
                maxLines: 2,
                validator: (value) => value == null || value.trim().isEmpty
                    ? (widget.savedLanguage == 'en' ? 'Please enter store address' : 'Pakilagay ang address ng tindahan')
                    : null,
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _isLoading ? null : _saveAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _isLoading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(widget.savedLanguage == 'en' ? 'Continue to App' : 'Magpatuloy'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}