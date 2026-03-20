import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class StatsScreen extends StatelessWidget {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  StatsScreen({super.key});

  Future<Map<String, dynamic>> _getStats() async {
    try {
      final posts = await _dbHelper.getAllPosts();
      
      int totalPosts = posts.length;
      int totalWords = posts.fold(0, (sum, post) => sum + post.content.split(' ').length);
      double avgWordsPerPost = totalPosts > 0 ? totalWords / totalPosts : 0;
      
      // Find most active author
      Map<String, int> authorCounts = {};
      for (var post in posts) {
        authorCounts[post.author] = (authorCounts[post.author] ?? 0) + 1;
      }
      String mostActiveAuthor = '';
      int maxPosts = 0;
      authorCounts.forEach((author, count) {
        if (count > maxPosts) {
          maxPosts = count;
          mostActiveAuthor = author;
        }
      });
      
      // Get today's posts
      final now = DateTime.now();
      final todayPosts = posts.where((post) =>
        post.createdAt.year == now.year &&
        post.createdAt.month == now.month &&
        post.createdAt.day == now.day
      ).length;
      
      return {
        'totalPosts': totalPosts,
        'totalWords': totalWords,
        'avgWords': avgWordsPerPost.toStringAsFixed(1),
        'mostActiveAuthor': mostActiveAuthor,
        'authorPostCount': maxPosts,
        'todayPosts': todayPosts,
      };
    } catch (e) {
      return {'error': e.toString()};
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Statistics'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _getStats(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          
          if (snapshot.hasError || snapshot.data?.containsKey('error') == true) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                  const SizedBox(height: 16),
                  Text('Error loading stats'),
                ],
              ),
            );
          }
          
          final stats = snapshot.data!;
          
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildStatCard(
                'Total Posts',
                stats['totalPosts'].toString(),
                Icons.post_add,
                Colors.blue,
              ),
              _buildStatCard(
                'Total Words',
                stats['totalWords'].toString(),
                Icons.abc,
                Colors.green,
              ),
              _buildStatCard(
                'Avg Words/Post',
                stats['avgWords'].toString(),
                Icons.calculate,
                Colors.orange,
              ),
              if (stats['mostActiveAuthor'].isNotEmpty)
                _buildStatCard(
                  'Most Active Author',
                  stats['mostActiveAuthor'],
                  Icons.person,
                  Colors.purple,
                  subtitle: '${stats['authorPostCount']} posts',
                ),
              _buildStatCard(
                "Today's Posts",
                stats['todayPosts'].toString(),
                Icons.today,
                Colors.teal,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color, {
    String? subtitle,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}