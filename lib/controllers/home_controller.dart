import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:golpo/controllers/auth_controller.dart';
import 'package:golpo/models/chat_model.dart';
import 'package:golpo/models/notification_model.dart';
import 'package:golpo/models/user_model.dart';
import 'package:golpo/routes/app_routes.dart';
import 'package:golpo/services/firestore_service.dart';

class HomeController extends GetxController {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthController _authController = Get.find<AuthController>();

  final RxList<ChatModel> _allChats = <ChatModel>[].obs;
  final RxList<ChatModel> _filteredChats = <ChatModel>[].obs;
  final RxList<NotificationModel> _notifications = <NotificationModel>[].obs;
  final RxBool _isLoading = false.obs;
  final RxString _error = ''.obs;
  final RxMap<String, UserModel> _users = <String, UserModel>{}.obs;
  final RxString _searchQuery = ''.obs;
  final RxBool _isSearching = false.obs;
  final RxString _activeFilter = 'All'.obs;

  List<ChatModel> get chats => _getFilteredChats();
  List<ChatModel> get allChats => _allChats;
  List<ChatModel> get filteredChats => _filteredChats;
  List<NotificationModel> get notifications => _notifications;
  bool get isLoading => _isLoading.value;
  String get error => _error.value;
  Map<String, UserModel> get users => _users;
  String get searchQuery => _searchQuery.value;
  bool get isSearching => _isSearching.value;
  String get activeFilter => _activeFilter.value;

  // init
  @override
  void onInit() {
    super.onInit();
    _loadChats();
    _loadNotifications();
    _loadUsers();
  }

  void _loadChats() {
    final currentUserId = _authController.user?.uid;
    if (currentUserId != null) {
      _allChats.bindStream(_firestoreService.getUserChatsStream(currentUserId));
      ever(_allChats, (_) {
        if (_isSearching.value && _searchQuery.value.isNotEmpty) {
          _performSearch(_searchQuery.value);
        }
      });

      ever(_activeFilter, (_) {
        if (_searchQuery.value.isNotEmpty) {
          _performSearch(_searchQuery.value);
        }
      });
    }
  }

  void _loadUsers() {
    _users.bindStream(
      _firestoreService.getAllUsersStream().map((userList) {
        Map<String, UserModel> userMap = {};
        for (var user in userList) {
          userMap[user.id] = user;
        }
        return userMap;
      }),
    );
  }

  void _loadNotifications() {
    final currentUserId = _authController.user?.uid;
    if (currentUserId != null) {
      _notifications.bindStream(
        _firestoreService.getNotificationsStream(currentUserId),
      );
    }
  }

  UserModel? getOtherUser(ChatModel chat) {
    final currentUserId = _authController.user?.uid;
    if (currentUserId != null) {
      final otherUserId = chat.getOtherParticipant(currentUserId);
      return _users[otherUserId];
    }
    return null;
  }

  String formatLastMessageTime(DateTime? timestamp) {
    if (timestamp == null) return '';
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hr ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} day${difference.inDays > 1 ? 's' : ''} ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year}';
    }
  }

  List<ChatModel> _getFilteredChats() {
    List<ChatModel> baseList =
        _isSearching.value && _searchQuery.value.isNotEmpty
        ? _filteredChats
        : _allChats;
    switch (_activeFilter.value) {
      case 'Unread':
        return _applyUnreadFilter(baseList);
      case 'Recent':
        return _applyRecentFilter(baseList);
      case 'Active':
        return _applyActiveFilter(baseList);
      case 'All':
      default:
        return baseList;
    }
  }

  List<ChatModel> _applyUnreadFilter(List<ChatModel> chats) {
    final currentUserId = _authController.user?.uid;
    if (currentUserId == null) return chats;
    return chats
        .where(
          (chat) =>
              chat.unreadCount[currentUserId] != null &&
              chat.unreadCount[currentUserId]! > 0,
        )
        .toList();
  }

  List<ChatModel> _applyRecentFilter(List<ChatModel> chats) {
    List<ChatModel> sortedChats = List.from(chats);
    sortedChats.sort((a, b) {
      DateTime aTime =
          a.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      DateTime bTime =
          b.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return sortedChats;
  }

  List<ChatModel> _applyActiveFilter(List<ChatModel> chats) {
    final currentUserId = _authController.user?.uid;
    if (currentUserId == null) return chats;
    return chats.where((chat) {
      String otherUserId = chat.getOtherParticipant(currentUserId);
      UserModel? otherUser = _users[otherUserId];
      return otherUser != null && otherUser.isOnline;
    }).toList();
  }

  void setFilter(String filter) {
    _activeFilter.value = filter;
    if (filter == 'All') {
      _filteredChats.clear();
    } else {
      _filteredChats.value = _getFilteredChats();
    }
  }

  void clearAllFilters() {
    _activeFilter.value = 'All';
    _filteredChats.clear();
  }

  void onSearchChanged(String query) {
    _searchQuery.value = query;
    if (query.isNotEmpty) {
      _isSearching.value = true;
      _performSearch(query);
    } else {
      _clearSearch();
    }
  }

  void _performSearch(String query) {
    final lowerQuery = query.toLowerCase().trim();
    _filteredChats.value = _allChats.where((chat) {
      UserModel? otherUser = getOtherUser(chat);
      if (otherUser != null) {
        return otherUser.displayName.toLowerCase().contains(lowerQuery) ||
            otherUser.email.toLowerCase().contains(lowerQuery);
      }
      return false;
    }).toList();
    _sortSearchResults(lowerQuery);
  }

  void _sortSearchResults(String query) {
    _filteredChats.sort((a, b) {
      UserModel? aUser = getOtherUser(a);
      UserModel? bUser = getOtherUser(b);
      String aName = aUser?.displayName.toLowerCase() ?? '';
      String bName = bUser?.displayName.toLowerCase() ?? '';

      bool aStartsWith = aName.startsWith(query);
      bool bStartsWith = bName.startsWith(query);

      if (aStartsWith && !bStartsWith) {
        return -1;
      } else if (!aStartsWith && bStartsWith) {
        return 1;
      } else {
        return 0;
      }
    });
  }

  void _clearSearch() {
    _searchQuery.value = '';
    _isSearching.value = false;
    _filteredChats.clear();
  }

  void SearchUserByName(String name) {
    onSearchChanged(name);
  }

  void searchByLastMessage(String message) {
    onSearchChanged(message);
  }

  List<ChatModel> getUnreadChats() {
    return _applyUnreadFilter(_allChats);
  }

  List<ChatModel> getActiveChats() {
    return _applyActiveFilter(_allChats);
  }

  List<ChatModel> getRecentChats({int limit = 10}) {
    final recentChats = _applyRecentFilter(_allChats);
    final sortedChats = List<ChatModel>.from(recentChats);
    sortedChats.sort((a, b) {
      DateTime aTime =
          a.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      DateTime bTime =
          b.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
      return bTime.compareTo(aTime);
    });
    return sortedChats.take(limit).toList();
  }

  int getUnreadCount() {
    return getUnreadChats().length;
  }

  int getRecentCount() {
    return getRecentChats().length;
  }

  int getActiveCount() {
    return getActiveChats().length;
  }

  List<String> getSearchSuggestions() {
    final suggestions = <String>[];
    for (var chat in _allChats) {
      final otherUser = getOtherUser(chat);
      if (otherUser?.displayName != null) {
        suggestions.add(otherUser!.displayName!);
      }
    }
    return suggestions.toSet().toList();
  }

  void openChat(ChatModel chat) {
    final otherUser = getOtherUser(chat);
    if (otherUser != null) {
      Get.toNamed(
        AppRoutes.chat,
        arguments: {'chatId': chat.id, 'otherUser': otherUser},
      );
    }
  }

  void openFriends() {
    Get.toNamed(AppRoutes.friends);
  }

  void openNotifications() {
    Get.toNamed(AppRoutes.notifications);
  }

  Future<void> refreshChats() async {
    _isLoading.value = true;
    try {
      await Future.delayed(Duration(seconds: 1));
      if (_isSearching.value && _searchQuery.value.isNotEmpty) {
        _performSearch(_searchQuery.value);
      } else {
        _filteredChats.clear();
      }
    } catch (e) {
      _error.value = 'Failed to refresh chats: $e';
    } finally {
      _isLoading.value = false;
    }
  }

  int getTotalUnreadCount() {
    final currentUserId = _authController.user?.uid;
    if (currentUserId == null) return 0;
    int totalUnread = 0;
    for (var chat in _allChats) {
      totalUnread += chat.unreadCount[currentUserId]!;
    }
    return totalUnread;
  }

  int getUnreadNotificationsCount() {
    return _notifications.where((n) => !n.isRead).length;
  }

  Future<void> deleteChat(ChatModel chat) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      if (currentUserId == null) return;
      final otherUser = getOtherUser(chat);
      final result = await Get.dialog<bool>(
        AlertDialog(
          title: Text('Delete Chat'),
          content: Text(
            'Are you sure you want to delete the chat with ${otherUser?.displayName}? This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Get.back(result: true),
              style: TextButton.styleFrom(foregroundColor: Colors.redAccent),
              child: Text('Delete'),
            ),
          ],
        ),
      );
      if (result == true) {
        await _firestoreService.deleteChatForUser(currentUserId, chat.id);
        Get.snackbar(
          'Chat Deleted',
          'The chat with ${otherUser?.displayName} has been deleted.',
          backgroundColor: Colors.green.withOpacity(0.1),
          colorText: Colors.green,
          duration: Duration(seconds: 4),
        );
      }
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to delete chat: $e',
        backgroundColor: Colors.red.withOpacity(0.1),
        colorText: Colors.red,
        duration: Duration(seconds: 4),
      );
      print('Error deleting chat: $e');
    } finally {
      _isLoading.value = false;
    }
  }

  void clearError() {
    _error.value = '';
  }

  @override
  void onClose() {
    super.onClose();
  }

  void clearSearch() {
    _clearSearch();
  }
}
