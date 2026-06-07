class WordModel {
  final String id;
  final String englishWord;
  final String uzbekTranslation;
  final String exampleSentence;
  final String? imageUrl;
  final DateTime createdAt;

  WordModel({
    required this.id,
    required this.englishWord,
    required this.uzbekTranslation,
    required this.exampleSentence,
    this.imageUrl,
    required this.createdAt,
  });

  factory WordModel.fromJson(Map<String, dynamic> json) {
    return WordModel(
      id: json['id'] as String,
      englishWord: json['english_word'] as String,
      uzbekTranslation: json['uzbek_translation'] as String,
      exampleSentence: json['example_sentence'] as String,
      imageUrl: json['image_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'english_word': englishWord,
      'uzbek_translation': uzbekTranslation,
      'example_sentence': exampleSentence,
      'image_url': imageUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
