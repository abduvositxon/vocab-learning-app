import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:confetti/confetti.dart';
import '../../services/word_service.dart';
import '../../services/progress_service.dart';
import '../../services/auth_service.dart';
import '../../models/word_model.dart';
import '../../utils/app_theme.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  WordModel? _currentWord;
  List<String> _options = [];
  int _score = 0;
  int _totalQuestions = 0;
  bool _isAnswered = false;
  String? _selectedAnswer;
  final _confettiController = ConfettiController(duration: const Duration(seconds: 2));

  @override
  void initState() {
    super.initState();
    _generateQuestion();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _generateQuestion() {
    final wordService = Provider.of<WordService>(context, listen: false);
    final words = wordService.words;

    if (words.isEmpty) return;

    // Pick random word
    final random = Random();
    _currentWord = words[random.nextInt(words.length)];

    // Generate options (3 wrong + 1 correct)
    final wrongAnswers = words
        .where((w) => w.id != _currentWord!.id)
        .map((w) => w.uzbekTranslation)
        .toList()
      ..shuffle();

    _options = [
      _currentWord!.uzbekTranslation,
      ...wrongAnswers.take(3),
    ]..shuffle();

    setState(() {
      _isAnswered = false;
      _selectedAnswer = null;
    });
  }

  void _checkAnswer(String selectedAnswer) async {
    if (_isAnswered) return;

    final isCorrect = selectedAnswer == _currentWord!.uzbekTranslation;
    
    setState(() {
      _isAnswered = true;
      _selectedAnswer = selectedAnswer;
      _totalQuestions++;
      if (isCorrect) {
        _score++;
        _confettiController.play();
      }
    });

    // Update progress in database
    final authService = Provider.of<AuthService>(context, listen: false);
    final progressService = Provider.of<ProgressService>(context, listen: false);
    
    if (authService.currentUser != null) {
      await progressService.updateQuizStats(
        userId: authService.currentUser!.id,
        wordId: _currentWord!.id,
        isCorrect: isCorrect,
      );
    }

    // Show next question after delay
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) {
      _generateQuestion();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quiz', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Consumer<WordService>(
        builder: (context, wordService, _) {
          if (wordService.words.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.quiz, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'Quiz uchun so\'zlar yo\'q',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          if (_currentWord == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return Stack(
            children: [
              SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Score Card
                      _buildScoreCard(),
                      
                      const SizedBox(height: 32),
                      
                      // Question Card
                      _buildQuestionCard(),
                      
                      const SizedBox(height: 32),
                      
                      // Options
                      ..._options.map((option) => _buildOptionButton(option)),
                      
                      const SizedBox(height: 24),
                      
                      // Skip Button
                      if (!_isAnswered)
                        OutlinedButton(
                          onPressed: _generateQuestion,
                          child: const Text('O\'tkazib yuborish'),
                        ),
                    ],
                  ),
                ),
              ),
              
              // Confetti
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController,
                  blastDirectionality: BlastDirectionality.explosive,
                  particleDrag: 0.05,
                  emissionFrequency: 0.05,
                  numberOfParticles: 20,
                  gravity: 0.1,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildScoreCard() {
    final accuracy = _totalQuestions > 0 ? (_score / _totalQuestions * 100) : 0.0;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppTheme.primaryGradient,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryColor.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildScoreItem('Ball', _score.toString()),
          Container(
            width: 2,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildScoreItem('Savollar', _totalQuestions.toString()),
          Container(
            width: 2,
            height: 40,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          _buildScoreItem('Aniqlik', '${accuracy.toStringAsFixed(0)}%'),
        ],
      ),
    );
  }

  Widget _buildScoreItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            'Bu so\'zning tarjimasi nima?',
            style: TextStyle(
              fontSize: 16,
              color: AppTheme.textSecondaryColor,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _currentWord!.englishWord,
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOptionButton(String option) {
    final isCorrect = option == _currentWord!.uzbekTranslation;
    final isSelected = option == _selectedAnswer;
    
    Color backgroundColor = Colors.white;
    Color textColor = AppTheme.textPrimaryColor;
    Color borderColor = Colors.grey.shade300;
    
    if (_isAnswered) {
      if (isCorrect) {
        backgroundColor = AppTheme.secondaryColor;
        textColor = Colors.white;
        borderColor = AppTheme.secondaryColor;
      } else if (isSelected) {
        backgroundColor = AppTheme.accentColor;
        textColor = Colors.white;
        borderColor = AppTheme.accentColor;
      }
    } else if (isSelected) {
      backgroundColor = AppTheme.primaryColor.withValues(alpha: 0.1);
      borderColor = AppTheme.primaryColor;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _checkAnswer(option),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 5,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  option,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
              if (_isAnswered && isCorrect)
                const Icon(Icons.check_circle, color: Colors.white),
              if (_isAnswered && isSelected && !isCorrect)
                const Icon(Icons.cancel, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
