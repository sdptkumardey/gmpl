import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import 'login_screen.dart';
import 'custom_drawer.dart';

/// Model for a single notification
class NotificationModel {
  final String id;
  final String groupName;
  final String title;
  final String description;
  final String renewalDate;
  final String remindFromDate;

  NotificationModel({
    required this.id,
    required this.groupName,
    required this.title,
    required this.description,
    required this.renewalDate,
    required this.remindFromDate,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      groupName: json['gmpl_noti_group_name'] as String,
      title: json['title'] as String,
      description: json['description'] as String,
      renewalDate: json['renewal_date'] as String,
      remindFromDate: json['remind_from_date'] as String,
    );
  }
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({Key? key}) : super(key: key);
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _isLoading = true;
  String _userName = '';
  String _userId   = '';
  String _mob      = '';
  List<NotificationModel> _notifications = [];

  @override
  void initState() {
    super.initState();
    _loadProfileAndFetch();
  }

  Future<void> _loadProfileAndFetch() async {
    final prefs = await SharedPreferences.getInstance();
    _userId   = prefs.getString('user_id') ?? '';
    _mob      = prefs.getString('mob')     ?? '';
    _userName = prefs.getString('name')    ?? '';
    print(_userId+' --- '+_mob+' ---- '+_userName);
    await _checkLoginAndAttendance();
    await _fetchNotifications();
  }

  Future<void> _checkLoginAndAttendance() async {
print('Calling _checkLoginAndAttendance function');
print(_userId+' --- '+_mob+' ---- '+_userName);
    if (_userId != null) {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        await http.post(
          Uri.parse("https://krishnatechslg.co.in/gmpl/native_app/save_fcm_token.php?subject=fcm&action=token"),
          body: {
            "user_id": _userId,
            "fcm_token": token,
          },
        );
      }
    }
  }



  Future<void> _fetchNotifications() async {
    setState(() => _isLoading = true);
    try {
      final response = await http.post(
        Uri.parse(
            'https://krishnatechslg.co.in/gmpl/native_app/notification.php?subject=notification&action=view'
        ),
        body: {
          'user_id': _userId,
          'mob':      _mob,
        },
      );
      final data = jsonDecode(response.body);
      if (data['status'] == true) {
        _notifications = (data['ms_noti'] as List)
            .map((e) => NotificationModel.fromJson(e))
            .toList();
      } else {
        _notifications = [];
      }
    } catch (_) {
      _notifications = [];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Widget buildNotificationCard(NotificationModel n) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: IntrinsicHeight(                        // ← force row to the tallest child
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,  // ← stretch children vertically
          children: [
            // Full‐height accent stripe
            Container(
              width: 4,
              decoration: const BoxDecoration(
                color: Color(0xFF80174f),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
              ),
            ),

            // Remaining content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title
                    Text(
                      n.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF434c5e),
                      ),
                    ),
                    const SizedBox(height: 2),

                    // Group name
                    Text(
                      n.groupName,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),

                    // Single‐line description
                    Text(
                      n.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 6),

                    // Dates row
                    Row(
                      children: [
                        const Icon(Icons.calendar_today,
                            size: 12, color: Color(0xFF80174f)),
                        const SizedBox(width: 4),
                        Text(
                          n.renewalDate,
                          style: const TextStyle(fontSize: 12),
                        ),
                        const SizedBox(width: 16),
                        const Icon(Icons.notifications_active,
                            size: 12, color: Color(0xFF80174f)),
                        const SizedBox(width: 4),
                        Text(
                          n.remindFromDate,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF80174f),
        iconTheme: const IconThemeData(color: Colors.white),
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white,
              child: Text(
                _userName.isNotEmpty ? _userName[0].toUpperCase() : '',
                style: const TextStyle(
                  color: Color(0xFF80174f),
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _userName,
                style: const TextStyle(color: Colors.white, fontSize: 18),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(onPressed: _logout, icon: const Icon(Icons.logout)),
        ],
      ),
      drawer: CustomDrawer(userName: _userName),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? const Center(child: Text("No notifications"))
          : RefreshIndicator(
        onRefresh: _fetchNotifications,
        child: ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: _notifications.length,
          itemBuilder: (context, i) =>
              buildNotificationCard(_notifications[i]),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadProfileAndFetch,
        backgroundColor: const Color(0xFF80174f),
        child: const Icon(Icons.refresh, color: Colors.white),
      ),
    );
  }
}
