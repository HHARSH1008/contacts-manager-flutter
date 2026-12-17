
import 'package:flutter/material.dart';

import 'core/router/app_router.dart';

class ContactsManagerApp extends StatelessWidget {
  const ContactsManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Contacts Manager',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
        ),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
      ),
      routerConfig: appRouter,
    );
  }
}
