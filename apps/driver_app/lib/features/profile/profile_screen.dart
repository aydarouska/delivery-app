import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared/shared.dart';

import '../../services/push_service.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    final email = ref.watch(authRepositoryProvider).currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(title: Text(tr('Account', 'حسابي'))),
      body: AsyncValueView(
        value: profile,
        data: (p) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.delivery_dining)),
                title: Text(
                  p?.fullName ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text('$email\n${p?.phone ?? ''}'),
                isThreeLine: true,
              ),
            ),
            const SizedBox(height: 16),
            const LanguageCard(),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                leading: Icon(
                  Icons.logout,
                  color: Theme.of(context).colorScheme.error,
                ),
                title: Text(tr('Sign out', 'تسجيل خروج')),
                onTap: () async {
                  await ref.read(pushServiceProvider).unregister();
                  await ref.read(authRepositoryProvider).signOut();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
