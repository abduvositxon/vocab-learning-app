import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_progress_model.dart';

class ProgressService extends ChangeNotifier {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<UserProgressModel> _progressList = [];
  bool _isLoading = false;

  List<UserProgressModel> get progressList => _progressList;
  bool get isLoading => _isLoading;

  // Get user progress for all words
  Future<void> fetchUserProgress(String userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final response = await _supabase
          .from('user_progress')
          .select()
          .eq('user_id', userId);

      _progressList = (response as List)
          .map((progress) => UserProgressModel.fromJson(progress))
          .toList();
    } catch (e) {
      debugPrint('Error fetching progress: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Check if word is learned
  bool isWordLearned(String wordId) {
    return _progressList.any(
      (progress) => progress.wordId == wordId && progress.isLearned,
    );
  }

  // Get progress for specific word
  UserProgressModel? getWordProgress(String wordId) {
    try {
      return _progressList.firstWhere(
        (progress) => progress.wordId == wordId,
      );
    } catch (e) {
      return null;
    }
  }

  // Mark word as learned
  Future<bool> markWordAsLearned(String userId, String wordId) async {
    try {
      final existingProgress = getWordProgress(wordId);

      if (existingProgress != null) {
        // Update existing progress
        await _supabase.from('user_progress').update({
          'is_learned': true,
          'last_reviewed': DateTime.now().toIso8601String(),
        }).eq('id', existingProgress.id);
      } else {
        // Create new progress entry
        await _supabase.from('user_progress').insert({
          'user_id': userId,
          'word_id': wordId,
          'is_learned': true,
          'quiz_attempts': 0,
          'correct_answers': 0,
          'last_reviewed': DateTime.now().toIso8601String(),
        });
      }

      await fetchUserProgress(userId);
      return true;
    } catch (e) {
      debugPrint('Error marking word as learned: $e');
      return false;
    }
  }

  // Update quiz statistics
  Future<bool> updateQuizStats({
    required String userId,
    required String wordId,
    required bool isCorrect,
  }) async {
    try {
      final existingProgress = getWordProgress(wordId);

      if (existingProgress != null) {
        await _supabase.from('user_progress').update({
          'quiz_attempts': existingProgress.quizAttempts + 1,
          'correct_answers': existingProgress.correctAnswers + (isCorrect ? 1 : 0),
          'last_reviewed': DateTime.now().toIso8601String(),
        }).eq('id', existingProgress.id);
      } else {
        await _supabase.from('user_progress').insert({
          'user_id': userId,
          'word_id': wordId,
          'is_learned': false,
          'quiz_attempts': 1,
          'correct_answers': isCorrect ? 1 : 0,
          'last_reviewed': DateTime.now().toIso8601String(),
        });
      }

      await fetchUserProgress(userId);
      return true;
    } catch (e) {
      debugPrint('Error updating quiz stats: $e');
      return false;
    }
  }

  // Get learned words count
  int getLearnedWordsCount() {
    return _progressList.where((progress) => progress.isLearned).length;
  }

  // Get total quiz accuracy
  double getOverallAccuracy() {
    if (_progressList.isEmpty) return 0.0;
    
    int totalAttempts = 0;
    int totalCorrect = 0;
    
    for (var progress in _progressList) {
      totalAttempts += progress.quizAttempts;
      totalCorrect += progress.correctAnswers;
    }
    
    if (totalAttempts == 0) return 0.0;
    return (totalCorrect / totalAttempts) * 100;
  }
}
