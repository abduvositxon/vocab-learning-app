import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/word_service.dart';
import '../services/progress_service.dart';
import '../models/word_model.dart';
import '../utils/app_theme.dart';
import '../services/tts_service.dart';

class LearnedWordsScreen extends StatelessWidget {
  const LearnedWordsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('O\'rganilgan so\'zlar', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.secondaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer2<WordService, ProgressService>(
        builder: (context, wordService, progressService, _) {
          final learnedWords = wordService.words
              .where((word) => progressService.isWordLearned(word.id))
              .toList();

          if (learnedWords.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 80, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'Hali o\'rganilgan so\'zlar yo\'q',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'So\'zlarni o\'rganib, bu ro\'yxatni to\'ldiring!',
                    style: TextStyle(fontSize: 14, color: Colors.grey.shade500),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Stats Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: AppTheme.successGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.secondaryColor.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Icon(Icons.emoji_events, size: 48, color: Colors.white),
                    const SizedBox(height: 8),
                    Text(
                      '${learnedWords.length} ta so\'z',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const Text(
                      'o\'rganildi',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Learned Words List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: learnedWords.length,
                  itemBuilder: (context, index) {
                    final word = learnedWords[index];
                    final progress = progressService.getWordProgress(word.id);
                    
                    return _LearnedWordCard(word: word, progress: progress);
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _LearnedWordCard extends StatelessWidget {
  final WordModel word;
  final dynamic progress;

  const _LearnedWordCard({
    required this.word,
    this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final ttsService = TtsService();
    final accuracy = progress != null && progress.quizAttempts > 0
        ? (progress.correctAnswers / progress.quizAttempts * 100)
        : 0.0;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () => ttsService.speak(word.englishWord),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Checkmark Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.secondaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.check_circle,
                  color: AppTheme.secondaryColor,
                  size: 28,
                ),
              ),
              
              const SizedBox(width: 16),
              
              // Word Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      word.englishWord,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimaryColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      word.uzbekTranslation,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                    if (progress != null && progress.quizAttempts > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.quiz,
                            size: 14,
                            color: Colors.grey.shade600,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Quiz: ${progress.quizAttempts} urinish',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Icon(
                            Icons.star,
                            size: 14,
                            color: accuracy >= 80
                                ? AppTheme.secondaryColor
                                : AppTheme.accentColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${accuracy.toStringAsFixed(0)}% to\'g\'ri',
                            style: TextStyle(
                              fontSize: 12,
                              color: accuracy >= 80
                                  ? AppTheme.secondaryColor
                                  : AppTheme.accentColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              
              // Audio Button
              IconButton(
                icon: const Icon(Icons.volume_up),
                color: AppTheme.primaryColor,
                onPressed: () => ttsService.speak(word.englishWord),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
