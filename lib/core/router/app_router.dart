
import 'package:go_router/go_router.dart';

import '../../features/contacts/presentation/screens/contacts_list_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'contacts',
      builder: (context, state) {
        return const ContactsListScreen();
      },
    ),
  ],
);
