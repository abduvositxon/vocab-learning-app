import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/word_service.dart';
import '../../services/progress_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/flashcard_widget.dart';
import '../../utils/app_theme.dart';

class FlashcardsScreen extends StatefulWidget {
  const FlashcardsScreen({super.key});

  @override
  State<FlashcardsScreen> createState() => _FlashcardsScreenState();
}

class _FlashcardsScreenState extends State<FlashcardsScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();
  String _searchQuery = '';

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('So\'zlar', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: _showSearchDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<WordService>(context, listen: false).fetchWords();
            },
          ),
        ],
      ),
      body: Consumer2<WordService, ProgressService>(
        builder: (context, wordService, progressService, _) {
          if (wordService.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (wordService.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  Text(wordService.error!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => wordService.fetchWords(),
                    child: const Text('Qayta urinish'),
                  ),
                ],
              ),
            );
          }

          final words = _searchQuery.isEmpty
              ? wordService.words
              : wordService.searchWords(_searchQuery);

          if (words.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'Hali so\'zlar yo\'q',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              // Progress Indicator
              Container(
                padding: const EdgeInsets.all(16),
                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${_currentIndex + 1} / ${words.length}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    Text(
                      'O\'rganilgan: ${progressService.getLearnedWordsCount()}',
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ),
              
              // Flashcards
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentIndex = index);
                  },
                  itemCount: words.length,
                  itemBuilder: (context, index) {
                    final word = words[index];
                    final isLearned = progressService.isWordLearned(word.id);
                    
                    return Padding(
                      padding: const EdgeInsets.all(24),
                      child: FlashcardWidget(
                        word: word,
                        isLearned: isLearned,
                        onMarkAsLearned: () async {
                          final authService = Provider.of<AuthService>(
                            context,
                            listen: false,
                          );
                          
                          if (authService.currentUser != null) {
                            await progressService.markWordAsLearned(
                              authService.currentUser!.id,
                              word.id,
                            );
                            
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('So\'z o\'rganilgan deb belgilandi! 🎉'),
                                  backgroundColor: AppTheme.secondaryColor,
                                ),
                              );
                            }
                          }
                        },
                      ),
                    );
                  },
                ),
              ),
              
              // Navigation Buttons
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios),
                      iconSize: 32,
                      color: _currentIndex > 0 ? AppTheme.primaryColor : Colors.grey,
                      onPressed: _currentIndex > 0
                          ? () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            }
                          : null,
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        words[_currentIndex].englishWord,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios),
                      iconSize: 32,
                      color: _currentIndex < words.length - 1
                          ? AppTheme.primaryColor
                          : Colors.grey,
                      onPressed: _currentIndex < words.length - 1
                          ? () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeInOut,
                              );
                            }
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showSearchDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('So\'z qidirish'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'So\'z kiriting...',
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (value) {
            setState(() => _searchQuery = value);
            Navigator.pop(context);
          },
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _searchQuery = '');
              Navigator.pop(context);
            },
            child: const Text('Tozalash'),
          ),
        ],
      ),
    );
  }
}
