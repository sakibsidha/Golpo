import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:golpo/theme/app_theme.dart';

class StoryModel {
  final String id;
  final String authorName;
  final String authorInitial;
  final Color avatarColor;
  final String content;
  final String timeAgo;
  final int likes;
  final int comments;

  const StoryModel({
    required this.id,
    required this.authorName,
    required this.authorInitial,
    required this.avatarColor,
    required this.content,
    required this.timeAgo,
    required this.likes,
    required this.comments,
  });
}

const List<StoryModel> _dummyStories = [
  StoryModel(
    id: '1',
    authorName: 'Rafi Ahmed',
    authorInitial: 'R',
    avatarColor: Color(0xFF6C63FF),
    content:
        'Just finished my finals! Three years of hard work and it all comes down to this moment. Feeling exhausted but so proud. 🎓',
    timeAgo: '2m ago',
    likes: 34,
    comments: 8,
  ),
  StoryModel(
    id: '2',
    authorName: 'Nadia Islam',
    authorInitial: 'N',
    avatarColor: Color(0xFFFF6584),
    content:
        'Tried making biryani from scratch today for the first time. It actually turned out decent! Maybe I have a hidden talent 😂',
    timeAgo: '15m ago',
    likes: 57,
    comments: 12,
  ),
  StoryModel(
    id: '3',
    authorName: 'Tanvir Hassan',
    authorInitial: 'T',
    avatarColor: Color(0xFF43B89C),
    content:
        'Rain in Dhaka hits different when you\'re sitting by the window with a hot cup of cha. Some days are just perfect like that.',
    timeAgo: '42m ago',
    likes: 89,
    comments: 21,
  ),
  StoryModel(
    id: '4',
    authorName: 'Sadia Akter',
    authorInitial: 'S',
    avatarColor: Color(0xFFFFA500),
    content:
        'Started reading again after years of not picking up a book. Currently on "The Alchemist" and I don\'t know why I waited this long.',
    timeAgo: '1h ago',
    likes: 45,
    comments: 6,
  ),
  StoryModel(
    id: '5',
    authorName: 'Imran Hossain',
    authorInitial: 'I',
    avatarColor: Color(0xFF2196F3),
    content:
        'Power cut for 3 hours and I realized how dependent I am on my phone. Ended up talking to my family for the first time in weeks. Not bad honestly.',
    timeAgo: '2h ago',
    likes: 112,
    comments: 33,
  ),
  StoryModel(
    id: '6',
    authorName: 'Mitu Chowdhury',
    authorInitial: 'M',
    avatarColor: Color(0xFFE91E63),
    content:
        'Got a job offer today. Six months of grinding and rejections finally paid off. To everyone still searching — keep going, it\'s worth it. 💪',
    timeAgo: '3h ago',
    likes: 203,
    comments: 47,
  ),
  StoryModel(
    id: '7',
    authorName: 'Farhan Kabir',
    authorInitial: 'F',
    avatarColor: Color(0xFF9C27B0),
    content:
        'Unpopular opinion: evening walks in your neighborhood beat any gym session. Fresh air, no membership fee, and actual peace of mind.',
    timeAgo: '5h ago',
    likes: 76,
    comments: 19,
  ),
  StoryModel(
    id: '8',
    authorName: 'Laboni Begum',
    authorInitial: 'L',
    avatarColor: Color(0xFF00BCD4),
    content:
        'My little cousin asked me today why the sky is blue and I had no idea how to explain it properly. I have a CS degree and failed a 6-year-old 😭',
    timeAgo: '7h ago',
    likes: 158,
    comments: 41,
  ),
];

class StoriesView extends StatefulWidget {
  const StoriesView({Key? key}) : super(key: key);

  @override
  State<StoriesView> createState() => _StoriesViewState();
}

class _StoriesViewState extends State<StoriesView> {
  final Set<String> _likedStories = {};

  // each story tracks its current like count (starts from dummy data)
  late final Map<String, int> _likeCounts;

  @override
  void initState() {
    super.initState();
    _likeCounts = {for (final s in _dummyStories) s.id: s.likes};
  }

  void _toggleLike(StoryModel story) {
    setState(() {
      if (_likedStories.contains(story.id)) {
        _likedStories.remove(story.id);
        _likeCounts[story.id] = (_likeCounts[story.id] ?? 1) - 1;
      } else {
        _likedStories.add(story.id);
        _likeCounts[story.id] = (_likeCounts[story.id] ?? 0) + 1;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: ListView.builder(
        padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        itemCount: _dummyStories.length,
        itemBuilder: (context, index) {
          final story = _dummyStories[index];
          return _buildStoryCard(story);
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      foregroundColor: AppTheme.textPrimaryColor,
      elevation: 0,
      automaticallyImplyLeading: false,
      title: Text(
        'Golpo',
        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
      ),
      actions: [
        Container(
          margin: EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: AppTheme.primaryColor,
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            onPressed: _showComingSoonSnackbar,
            icon: Icon(Icons.edit_outlined, color: Colors.white, size: 20),
            tooltip: 'Post a story',
          ),
        ),
      ],
    );
  }

  Widget _buildStoryCard(StoryModel story) {
    final isLiked = _likedStories.contains(story.id);
    final likeCount = _likeCounts[story.id] ?? story.likes;

    return Container(
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Author row
            Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: story.avatarColor,
                  child: Text(
                    story.authorInitial,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        story.authorName,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimaryColor,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        story.timeAgo,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.more_horiz, color: AppTheme.textSecondaryColor),
              ],
            ),

            SizedBox(height: 14),

            // Story content
            Text(
              story.content,
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.textPrimaryColor,
                height: 1.5,
              ),
            ),

            SizedBox(height: 16),

            // Divider
            Divider(height: 1, color: Colors.grey[200]),

            SizedBox(height: 10),

            // Like and comment row
            Row(
              children: [
                // Like button
                GestureDetector(
                  onTap: () => _toggleLike(story),
                  child: Row(
                    children: [
                      AnimatedSwitcher(
                        duration: Duration(milliseconds: 200),
                        child: Icon(
                          isLiked
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          key: ValueKey(isLiked),
                          color: isLiked
                              ? Colors.red
                              : AppTheme.textSecondaryColor,
                          size: 22,
                        ),
                      ),
                      SizedBox(width: 6),
                      Text(
                        '$likeCount',
                        style: TextStyle(
                          fontSize: 14,
                          color: isLiked
                              ? Colors.red
                              : AppTheme.textSecondaryColor,
                          fontWeight: isLiked
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(width: 24),

                // Comment button
                GestureDetector(
                  onTap: _showComingSoonSnackbar,
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: AppTheme.textSecondaryColor,
                        size: 20,
                      ),
                      SizedBox(width: 6),
                      Text(
                        '${story.comments}',
                        style: TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondaryColor,
                        ),
                      ),
                    ],
                  ),
                ),

                Spacer(),

                // Share button
                GestureDetector(
                  onTap: _showComingSoonSnackbar,
                  child: Icon(
                    Icons.share_outlined,
                    color: AppTheme.textSecondaryColor,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showComingSoonSnackbar() {
    Get.snackbar(
      'Coming Soon',
      'This feature is not available yet.',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: AppTheme.primaryColor,
      colorText: Colors.white,
      margin: EdgeInsets.all(16),
      borderRadius: 12,
      duration: Duration(seconds: 2),
    );
  }
}
