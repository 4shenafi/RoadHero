import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/di/injection_container.dart';
import '../bloc/support_cubit.dart';

class SupportListScreen extends StatelessWidget {
  const SupportListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SupportCubit>()..loadThreads(),
      child: const _SupportListBody(),
    );
  }
}

class _SupportListBody extends StatelessWidget {
  const _SupportListBody();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppLocalizations.tr('support')),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => context.pushNamed(AppRoutes.createSupport),
          ),
        ],
      ),
      body: BlocBuilder<SupportCubit, SupportState>(
        builder: (context, state) {
          if (state.status == SupportStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.status == SupportStatus.error) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.grey),
                  const SizedBox(height: 12),
                  Text(AppLocalizations.tr('error_generic')),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed: () => context.read<SupportCubit>().loadThreads(),
                    icon: const Icon(Icons.refresh),
                    label: Text(AppLocalizations.tr('retry')),
                  ),
                ],
              ),
            );
          }
          if (state.threads.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.support_agent, size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  Text(
                    AppLocalizations.tr('no_threads'),
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => context.pushNamed(AppRoutes.createSupport),
                    icon: const Icon(Icons.add),
                    label: Text(AppLocalizations.tr('new_ticket')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () => context.read<SupportCubit>().loadThreads(),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.threads.length,
              itemBuilder: (context, i) {
                final t = state.threads[i];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: CircleAvatar(
                      backgroundColor: t.isOpen
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : Colors.grey.shade100,
                      child: Icon(
                        t.threadType == 'DISPUTE' ? Icons.gavel : Icons.support_agent,
                        color: t.isOpen ? AppColors.primary : Colors.grey,
                        size: 20,
                      ),
                    ),
                    title: Text(t.subject, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (t.lastMessage != null)
                          Text(t.lastMessage!, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: t.isOpen ? Colors.green.shade50 : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                t.isOpen ? AppLocalizations.tr('open') : AppLocalizations.tr('closed'),
                                style: TextStyle(
                                  fontSize: 10, fontWeight: FontWeight.w600,
                                  color: t.isOpen ? Colors.green.shade700 : Colors.grey.shade600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(t.createdAt.length >= 10 ? t.createdAt.substring(0, 10) : t.createdAt,
                                style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
                          ],
                        ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: () => context.pushNamed(
                      AppRoutes.supportThread,
                      pathParameters: {'id': t.id.toString()},
                      extra: t.subject,
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
