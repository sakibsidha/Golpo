import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:golpo/controllers/auth_controller.dart';
import 'package:golpo/models/friend_request_model.dart';
import 'package:golpo/models/friendship_model.dart';
import 'package:golpo/models/user_model.dart';
import 'package:golpo/routes/app_routes.dart';
import 'package:golpo/services/firestore_service.dart';
import 'package:uuid/uuid.dart';

enum UserRelationshipStatus {
  none,
  friendRequestSent,
  friendRequestReceived,
  friends,
  blocked,
}

class UsersListController extends GetxController {
  final FirestoreService _firestoreService = FirestoreService();
  final AuthController _authController = Get.find<AuthController>();

  final RxList<UserModel> _users = <UserModel>[].obs;
  final RxList<UserModel> _filteredUsers = <UserModel>[].obs;
  final RxString _searchQuery = ''.obs;
  final RxBool _isLoading = false.obs;
  final RxString _error = ''.obs;
  final Uuid _uuid = Uuid();

  final RxMap<String, UserRelationshipStatus> _userRelationships =
      <String, UserRelationshipStatus>{}.obs;
  final RxList<FriendRequestModel> _sentRequests = <FriendRequestModel>[].obs;
  final RxList<FriendRequestModel> _receivedRequests =
      <FriendRequestModel>[].obs;

  final RxList<FriendshipModel> _friendships = <FriendshipModel>[].obs;

  List<UserModel> get filteredUsers => _filteredUsers;
  List<UserModel> get users => _users;
  bool get isLoading => _isLoading.value;
  String get error => _error.value;
  Map<String, UserRelationshipStatus> get userRelationships =>
      _userRelationships;

  String get searchQuery => _searchQuery.value;

  void clearSearch() {
    _searchQuery.value = '';
    _filterUsers();
  }

  @override
  void onInit() {
    super.onInit();
    _loadUsers();
    _loadRelationships();

    debounce(
      _sentRequests,
      (_) => _filterUsers(),
      time: Duration(milliseconds: 300),
    );
  }

  void _loadUsers() async {
    _users.bindStream(_firestoreService.getAllUsersStream());
    ever(_users, (List<UserModel> userList) {
      final currentUserId = _authController.user?.uid;
      final otherUsers = userList
          .where((user) => user.id != currentUserId)
          .toList();
      if (_searchQuery.value.isEmpty) {
        _filteredUsers.value = otherUsers;
      } else {
        _filterUsers();
      }
    });
  }

  void _loadRelationships() {
    final currentUserId = _authController.user?.uid;
    if (currentUserId != null) {
      _sentRequests.bindStream(
        _firestoreService.getSentFriendRequestsStream(currentUserId),
      );
      _receivedRequests.bindStream(
        _firestoreService.getFriendRequestsStream(currentUserId),
      );
      _friendships.bindStream(
        _firestoreService.getFriendsStream(currentUserId),
      );
      ever(_sentRequests, (_) => _updateAllRelationshipsStatus());
      ever(_receivedRequests, (_) => _updateAllRelationshipsStatus());
      ever(_friendships, (_) => _updateAllRelationshipsStatus());
      ever(_users, (_) => _updateAllRelationshipsStatus());
    }
  }

  void _updateAllRelationshipsStatus() {
    final currentUserId = _authController.user?.uid;
    if (currentUserId == null) return;
    for (var user in _users) {
      if (user.id != currentUserId) {
        final status = _calculateUserRelationshipStatus(user.id);
        _userRelationships[user.id] = status;
      }
    }
  }

  UserRelationshipStatus _calculateUserRelationshipStatus(String userId) {
    final currentUserId = _authController.user?.uid;
    if (currentUserId == null) return UserRelationshipStatus.none;

    final friendship = _friendships.firstWhereOrNull(
      (f) =>
          (f.user1Id == currentUserId && f.user2Id == userId) ||
          (f.user1Id == userId && f.user2Id == currentUserId),
    );

    if (friendship != null) {
      if (friendship.isBlocked) {
        return UserRelationshipStatus.blocked;
      } else {
        return UserRelationshipStatus.friends;
      }
    }

    final sentRequest = _sentRequests.firstWhereOrNull(
      (r) => r.receiverId == userId && r.status == FriendRequestStatus.pending,
    );

    final recievedRequest = _receivedRequests.firstWhereOrNull(
      (r) => r.senderId == userId && r.status == FriendRequestStatus.pending,
    );

    if (recievedRequest != null) {
      return UserRelationshipStatus.friendRequestReceived;
    }
    return UserRelationshipStatus.none;
  }

  void _filterUsers() {
    final currentUserId = _authController.user?.uid;
    final query = _searchQuery.value.toLowerCase();
    if (query.isEmpty) {
      _filteredUsers.value = _users
          .where((user) => user.id != currentUserId)
          .toList();
    } else {
      _filteredUsers.value = _users.where((user) {
        return user.id != currentUserId &&
            (user.displayName.toLowerCase().contains(query) ||
                user.email.toLowerCase().contains(query));
      }).toList();
    }
  }

  void updateSearchQuery(String query) {
    _searchQuery.value = query;
    _filterUsers();
  }

  Future<void> sendFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      Get.snackbar('Success', 'Friend request sent to ${user.displayName}');
      if (currentUserId != null) {
        final request = FriendRequestModel(
          id: _uuid.v4(),
          senderId: currentUserId,
          receiverId: user.id,
          createdAt: DateTime.now(),
        );

        await _firestoreService.sendFriendRequest(request);
        _userRelationships[user.id] = UserRelationshipStatus.friendRequestSent;
        Get.snackbar('Success', 'Friend request sent to ${user.displayName}');
      }
    } catch (e) {
      _userRelationships[user.id] = UserRelationshipStatus.none;
      _error.value = e.toString();
      print("Error sending friend request: $e");
      Get.snackbar('Error', 'Failed to send friend request');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> cancelFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      if (currentUserId != null) {
        final request = _sentRequests.firstWhereOrNull(
          (r) =>
              r.receiverId == user.id &&
              r.status == FriendRequestStatus.pending,
        );
        if (request != null) {
          await _firestoreService.cancelFriendRequest(request.id);
          _userRelationships[user.id] = UserRelationshipStatus.none;
          Get.snackbar('Success', 'Friend request cancelled');
        }
      }
    } catch (e) {
      _error.value = e.toString();
      print("Error cancelling friend request: $e");
      Get.snackbar('Error', 'Failed to cancel friend request');
    } finally {
      _isLoading.value = false;
    }
  }

  // accept req
  Future<void> acceptFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      if (currentUserId != null) {
        final request = _receivedRequests.firstWhereOrNull(
          (r) =>
              r.senderId == user.id && r.status == FriendRequestStatus.pending,
        );
        if (request != null) {
          await _firestoreService.respondToFriendRequest(
            request.id,
            FriendRequestStatus.accepted,
          );
          _userRelationships[user.id] = UserRelationshipStatus.friends;
          Get.snackbar('Success', 'Friend request accepted');
        }
      }
    } catch (e) {
      _error.value = e.toString();
      print("Error accepting friend request: $e");
      Get.snackbar('Error', 'Failed to accept friend request');
    } finally {
      _isLoading.value = false;
    }
  }

  // decline req
  Future<void> declineFriendRequest(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      if (currentUserId != null) {
        final request = _receivedRequests.firstWhereOrNull(
          (r) =>
              r.senderId == user.id && r.status == FriendRequestStatus.pending,
        );
        if (request != null) {
          await _firestoreService.respondToFriendRequest(
            request.id,
            FriendRequestStatus.declined,
          );
          _userRelationships[user.id] = UserRelationshipStatus.none;
          Get.snackbar('Success', 'Friend request declined');
        }
      }
    } catch (e) {
      _error.value = e.toString();
      print("Error declining friend request: $e");
      Get.snackbar('Error', 'Failed to decline friend request');
    } finally {
      _isLoading.value = false;
    }
  }

  Future<void> startChat(UserModel user) async {
    try {
      _isLoading.value = true;
      final currentUserId = _authController.user?.uid;
      if (currentUserId != null) {
        final relationship =
            _userRelationships[user.id] ?? UserRelationshipStatus.none;
        if (relationship != UserRelationshipStatus.friends) {
          Get.snackbar('Info', 'You can only start a chat with friends');
          return;
        }
        final chatId = await _firestoreService.createOrGetChat(
          currentUserId,
          user.id,
        );
        if (chatId != null) {
          Get.snackbar('Success', 'Chat started with ${user.displayName}');
          Get.toNamed(
            AppRoutes.chat,
            arguments: {'chatId': chatId, 'otherUser': user},
          );
        }
      }
    } catch (e) {
      _error.value = e.toString();
      print("Error starting chat: $e");
      Get.snackbar('Error', 'Failed to start chat');
    } finally {
      _isLoading.value = false;
    }
  }

  UserRelationshipStatus getUserRelationshipStatus(String userId) {
    return _userRelationships[userId] ?? UserRelationshipStatus.none;
  }

  String getRelationshipButtonText(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return 'Add Friend';
      case UserRelationshipStatus.friendRequestSent:
        return 'Request Sent';
      case UserRelationshipStatus.friendRequestReceived:
        return 'Accept';
      case UserRelationshipStatus.friends:
        return 'Message';
      case UserRelationshipStatus.blocked:
        return 'Blocked';
    }
  }

  IconData getRelationshipButtonIcon(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return Icons.person_add;
      case UserRelationshipStatus.friendRequestSent:
        return Icons.access_time;
      case UserRelationshipStatus.friendRequestReceived:
        return Icons.check;
      case UserRelationshipStatus.friends:
        return Icons.chat_bubble_outline;
      case UserRelationshipStatus.blocked:
        return Icons.block;
    }
  }

  Color getRelationshipButtonColor(UserRelationshipStatus status) {
    switch (status) {
      case UserRelationshipStatus.none:
        return Colors.blue;
      case UserRelationshipStatus.friendRequestSent:
        return Colors.orange;
      case UserRelationshipStatus.friendRequestReceived:
        return Colors.green;
      case UserRelationshipStatus.friends:
        return Colors.green;
      case UserRelationshipStatus.blocked:
        return Colors.red;
    }
  }

  void handleRelationshipAction(UserModel user) {
    final status = _userRelationships[user.id] ?? UserRelationshipStatus.none;
    switch (status) {
      case UserRelationshipStatus.none:
        sendFriendRequest(user);
        break;
      case UserRelationshipStatus.friendRequestSent:
        cancelFriendRequest(user);
        break;
      case UserRelationshipStatus.friendRequestReceived:
        acceptFriendRequest(user);
        break;
      case UserRelationshipStatus.friends:
        startChat(user);
        break;
      case UserRelationshipStatus.blocked:
        Get.snackbar('Info', 'You have blocked this user');
        break;
    }
  }

  String getLastSeenText(UserModel user) {
    if (user.isOnline)
      return 'Online';
    else {
      final now = DateTime.now();
      final difference = now.difference(user.lastSeen!);
      if (difference.inSeconds < 60) {
        return 'Last seen just now';
      } else if (difference.inMinutes < 60) {
        return 'Last seen: ${difference.inMinutes} m ago';
      } else if (difference.inHours < 24) {
        return 'Last seen: ${difference.inHours} h ago';
      } else {
        return 'Last seen: ${difference.inDays} d ago';
      }
    }
  }

  void clearError() {
    _error.value = '';
  }
}
