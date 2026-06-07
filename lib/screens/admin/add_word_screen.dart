import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import '../../services/word_service.dart';
import '../../models/word_model.dart';
import '../../utils/app_theme.dart';
import '../../config/supabase_config.dart';

class AddWordScreen extends StatefulWidget {
  final WordModel? wordToEdit;

  const AddWordScreen({super.key, this.wordToEdit});

  @override
  State<AddWordScreen> createState() => _AddWordScreenState();
}

class _AddWordScreenState extends State<AddWordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _englishController = TextEditingController();
  final _uzbekController = TextEditingController();
  final _exampleController = TextEditingController();
  
  File? _selectedImage;
  String? _existingImageUrl;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.wordToEdit != null) {
      _englishController.text = widget.wordToEdit!.englishWord;
      _uzbekController.text = widget.wordToEdit!.uzbekTranslation;
      _exampleController.text = widget.wordToEdit!.exampleSentence;
      _existingImageUrl = widget.wordToEdit!.imageUrl;
    }
  }

  @override
  void dispose() {
    _englishController.dispose();
    _uzbekController.dispose();
    _exampleController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
      });
    }
  }

  Future<String?> _uploadImage() async {
    if (_selectedImage == null) return _existingImageUrl;

    try {
      final supabase = Supabase.instance.client;
      final fileName = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final bytes = await _selectedImage!.readAsBytes();

      await supabase.storage
          .from(SupabaseConfig.wordImagesBucket)
          .uploadBinary(fileName, bytes);

      final imageUrl = supabase.storage
          .from(SupabaseConfig.wordImagesBucket)
          .getPublicUrl(fileName);

      return imageUrl;
    } catch (e) {
      debugPrint('Image upload error: $e');
      return null;
    }
  }

  Future<void> _saveWord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    // Upload image if selected
    final imageUrl = await _uploadImage();

    // Check if widget is still mounted before using context
    if (!mounted) {
      setState(() => _isLoading = false);
      return;
    }

    final wordService = Provider.of<WordService>(context, listen: false);
    bool success;

    if (widget.wordToEdit != null) {
      // Update existing word
      success = await wordService.updateWord(
        wordId: widget.wordToEdit!.id,
        englishWord: _englishController.text.trim(),
        uzbekTranslation: _uzbekController.text.trim(),
        exampleSentence: _exampleController.text.trim(),
        imageUrl: imageUrl,
      );
    } else {
      // Add new word
      success = await wordService.addWord(
        englishWord: _englishController.text.trim(),
        uzbekTranslation: _uzbekController.text.trim(),
        exampleSentence: _exampleController.text.trim(),
        imageUrl: imageUrl,
      );
    }

    // Check if widget is still mounted before using context
    if (!mounted) return;

    setState(() => _isLoading = false);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            widget.wordToEdit != null 
                ? 'So\'z tahrirlandi!' 
                : 'So\'z qo\'shildi!',
          ),
          backgroundColor: AppTheme.secondaryColor,
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Xatolik yuz berdi'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.wordToEdit != null ? 'So\'zni tahrirlash' : 'Yangi so\'z qo\'shish',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image Picker
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(_selectedImage!, fit: BoxFit.cover),
                        )
                      : _existingImageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(_existingImageUrl!, fit: BoxFit.cover),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.add_photo_alternate, size: 48, color: Colors.grey.shade400),
                                const SizedBox(height: 8),
                                Text(
                                  'Rasm qo\'shish (ixtiyoriy)',
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                ),
              ),
              
              const SizedBox(height: 24),
              
              // English Word
              TextFormField(
                controller: _englishController,
                decoration: const InputDecoration(
                  labelText: 'Inglizcha so\'z *',
                  prefixIcon: Icon(Icons.translate),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Inglizcha so\'zni kiriting';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 16),
              
              // Uzbek Translation
              TextFormField(
                controller: _uzbekController,
                decoration: const InputDecoration(
                  labelText: 'O\'zbekcha tarjima *',
                  prefixIcon: Icon(Icons.language),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'O\'zbekcha tarjimani kiriting';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 16),
              
              // Example Sentence
              TextFormField(
                controller: _exampleController,
                decoration: const InputDecoration(
                  labelText: 'Misol gap *',
                  prefixIcon: Icon(Icons.chat_bubble_outline),
                ),
                maxLines: 3,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Misol gapni kiriting';
                  }
                  return null;
                },
              ),
              
              const SizedBox(height: 32),
              
              // Save Button
              ElevatedButton(
                onPressed: _isLoading ? null : _saveWord,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        widget.wordToEdit != null ? 'Saqlash' : 'Qo\'shish',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
