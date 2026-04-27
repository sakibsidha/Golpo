import 'package:get/instance_manager.dart';
import 'package:get/route_manager.dart';
import 'package:golpo/controllers/friend_requests_controller.dart';
import 'package:golpo/controllers/friends_controller.dart';
import 'package:golpo/controllers/home_controller.dart';
import 'package:golpo/controllers/main_controller.dart';
import 'package:golpo/controllers/profile_controller.dart';
import 'package:golpo/controllers/users_list_controller.dart';
import 'package:golpo/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get/get_navigation/get_navigation.dart';
import 'package:golpo/views/auth/forgot_password_view.dart';
import 'package:golpo/views/auth/login_splash.dart';
import 'package:golpo/views/chat_view.dart';
import 'package:golpo/views/find_people_view.dart';
import 'package:golpo/views/friend_requests_view.dart';
import 'package:golpo/views/friends_view.dart';
import 'package:golpo/views/home_view.dart';
import 'package:golpo/views/main_view.dart';
import 'package:golpo/views/profile/change_password_view.dart';
import 'package:golpo/views/profile/profile_view.dart';
import 'package:golpo/views/auth/register_view.dart';
import 'package:golpo/views/auth/splash_view.dart';

class AppPages {
  static const initial = AppRoutes.splash;
  static final routes = [
    GetPage(name: AppRoutes.splash, page: () => const SplashView()),
    GetPage(name: AppRoutes.login, page: () => const LoginView()),
    GetPage(name: AppRoutes.register, page: () => const RegisterView()),
    GetPage(
      name: AppRoutes.forgotPassword,
      page: () => const ForgotPasswordView(),
    ),
    GetPage(
      name: AppRoutes.changePassword,
      page: () => const ChangePasswordView(),
    ),
    GetPage(
      name: AppRoutes.home,
      page: () => HomeView(),
      binding: BindingsBuilder(() {
        Get.put(HomeController());
      }),
    ),
    GetPage(
      name: AppRoutes.main,
      page: () => MainView(),
      binding: BindingsBuilder(() {
        Get.put(MainController());
      }),
    ),
    GetPage(
      name: AppRoutes.profile,
      page: () => const ProfileView(),
      binding: BindingsBuilder(() {
        Get.put(ProfileController());
      }),
    ),
    GetPage(
      name: AppRoutes.chat,
      page: () => ChatView(
        friend: Get.arguments,
      ), // get the friend passed via arguments
    ),
    GetPage(
      name: AppRoutes.usersList,
      page: () => FindPeopleView(),
      binding: BindingsBuilder(() {
        Get.put(UsersListController());
      }),
    ),
    GetPage(
      name: AppRoutes.friends,
      page: () => FriendsView(),
      binding: BindingsBuilder(() {
        Get.put(FriendsController());
      }),
    ),
    GetPage(
      name: AppRoutes.friendRequests,
      page: () => FriendRequestsView(),
      binding: BindingsBuilder(() {
        Get.put(FriendRequestsController());
      }),
    ),
    // GetPage(
    //   name: AppRoutes.notifications,
    //   page: () => const NotificationsView(),
    //   binding: BindingsBuilder(() {
    //     Get.put(NotificationsController());
    //   }),
    // ),
  ];
}
