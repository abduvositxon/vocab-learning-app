import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/word_model.dart';

class WordService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<WordModel> _words = [];
  bool _isLoading = false;
  String? _error;

  List<WordModel> get words => _words;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // Fetch all words
  Future<void> fetchWords() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final response = await _supabase
          .from('words')
          .select()
          .order('created_at', ascending: false);

      _words = (response as List)
          .map((word) => WordModel.fromJson(word))
          .toList();
      _error = null;
    } catch (e) {
      _error = 'Failed to load words: $e';
      debugPrint(_error);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Add new word (Admin only)
  Future<bool> addWord({
    required String englishWord,
    required String uzbekTranslation,
    required String exampleSentence,
    String? imageUrl,
  }) async {
    try {
      await _supabase.from('words').insert({
        'english_word': englishWord,
        'uzbek_translation': uzbekTranslation,
        'example_sentence': exampleSentence,
        'image_url': imageUrl,
      });

      await fetchWords();
      return true;
    } catch (e) {
      debugPrint('Error adding word: $e');
      return false;
    }
  }

  // Update word (Admin only)
  Future<bool> updateWord({
    required String wordId,
    required String englishWord,
    required String uzbekTranslation,
    required String exampleSentence,
    String? imageUrl,
  }) async {
    try {
      await _supabase.from('words').update({
        'english_word': englishWord,
        'uzbek_translation': uzbekTranslation,
        'example_sentence': exampleSentence,
        'image_url': imageUrl,
      }).eq('id', wordId);

      await fetchWords();
      return true;
    } catch (e) {
      debugPrint('Error updating word: $e');
      return false;
    }
  }

  // Delete word (Admin only)
  Future<bool> deleteWord(String wordId) async {
    try {
      await _supabase.from('words').delete().eq('id', wordId);
      await fetchWords();
      return true;
    } catch (e) {
      debugPrint('Error deleting word: $e');
      return false;
    }
  }

  // Search words
  List<WordModel> searchWords(String query) {
    if (query.isEmpty) return _words;
    
    final lowerQuery = query.toLowerCase();
    return _words.where((word) {
      return word.englishWord.toLowerCase().contains(lowerQuery) ||
          word.uzbekTranslation.toLowerCase().contains(lowerQuery);
    }).toList();
  }
}
