import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/status_badge.dart';
import '../../../../core/widgets/skeleton_loader.dart';
import '../../../../core/widgets/error_view.dart';
import '../../../../core/routes/app_router.dart';
import '../../data/models/service_request_model.dart';
import '../bloc/request_cubit.dart';

class ActivityTab extends StatefulWidget {
  const ActivityTab({super.key});

  @override
  State<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends State<ActivityTab>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    context.read<RequestCubit>().loadRequests();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('My Activity', style: AppTextStyles.h2),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabCtrl,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: "Active"),
            Tab(text: "History"),
          ],
        ),
      ),
      body: BlocBuilder<RequestCubit, RequestState>(
        builder: (context, state) {
          if (state.status == RequestStatus.loading) {
            return const SkeletonList();
          }
          if (state.status == RequestStatus.error) {
            return ErrorView(
              message: state.error ?? 'Something went wrong',
              onRetry: () => context.read<RequestCubit>().loadRequests(),
            );
          }
          return TabBarView(
            controller: _tabCtrl,
            children: [
              _buildList(state.active, "No active requests", isHistory: false),
              _buildList(state.history, "No history found", isHistory: true),
            ],
          );
        },
      ),
    );
  }

  Widget _buildList(
    List<ServiceRequestModel> items,
    String emptyMsg, {
    required bool isHistory,
  }) {
    if (items.isEmpty) {
      return EmptyView(
        title: emptyMsg,
        icon: isHistory ? Icons.history : Icons.hourglass_empty,
      );
    }

    return RefreshIndicator(
      onRefresh: () => context.read<RequestCubit>().refresh(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final r = items[i];
          return GestureDetector(
            onTap: () {
              if (r.isActive) {
                if (r.isScheduled) {
                  context.pushNamed(
                    AppRoutes.appointmentTracking,
                    pathParameters: {'id': r.id.toString()},
                    queryParameters: {'garageName': r.providerName ?? 'Garage'},
                  );
                } else {
                  context.pushNamed(
                    AppRoutes.tracking,
                    pathParameters: {'id': r.id.toString()},
                    queryParameters: {'garageName': r.providerName ?? 'Garage'},
                  );
                }
              } else {
                context.pushNamed(
                  AppRoutes.requestHistoryDetail,
                  pathParameters: {'id': r.id.toString()},
                );
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      isHistory ? Icons.check_circle_outline : Icons.car_repair,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.providerName ?? 'Garage',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          r.serviceType ?? 'General Assistance',
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          r.createdAt?.substring(0, 10) ?? '',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  StatusBadge.fromRequestStatus(r.status),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
