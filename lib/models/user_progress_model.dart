class UserProgressModel {
  final String id;
  final String userId;
  final String wordId;
  final bool isLearned;
  final int quizAttempts;
  final int correctAnswers;
  final DateTime lastReviewed;

  UserProgressModel({
    required this.id,
    required this.userId,
    required this.wordId,
    required this.isLearned,
    required this.quizAttempts,
    required this.correctAnswers,
    required this.lastReviewed,
  });

  factory UserProgressModel.fromJson(Map<String, dynamic> json) {
    return UserProgressModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      wordId: json['word_id'] as String,
      isLearned: json['is_learned'] as bool,
      quizAttempts: json['quiz_attempts'] as int,
      correctAnswers: json['correct_answers'] as int,
      lastReviewed: DateTime.parse(json['last_reviewed'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'word_id': wordId,
      'is_learned': isLearned,
      'quiz_attempts': quizAttempts,
      'correct_answers': correctAnswers,
      'last_reviewed': lastReviewed.toIso8601String(),
    };
  }
}
